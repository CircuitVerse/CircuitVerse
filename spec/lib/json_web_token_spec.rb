# frozen_string_literal: true

require "rails_helper"
require "jwt"
require "openssl"
require "base64"

RSpec.describe JsonWebToken do
  # Generate a fresh RSA key pair for tests
  let(:rsa_private) { OpenSSL::PKey::RSA.generate(2048) }
  let(:sample_payload) { { user_id: 1 } }
  let(:rsa_public) { rsa_private.public_key }

  before do
    # Stub the private_key and public_key methods to return the test keys
    allow(described_class).to receive_messages(private_key: rsa_private, public_key: rsa_public, previous_public_key: nil)
  end

  describe ".encode" do
    it "returns a JWT with an RFC 7638 thumbprint kid and rememberme defaulted to true" do
      token = described_class.encode(sample_payload)
      payload, header = JWT.decode(token, nil, false)
      expect(header["alg"]).to eq("RS256")
      expect(header["kid"]).to eq(described_class.jwk_for(rsa_private).kid)
      expect(payload["rememberme"]).to be(true)
    end
  end

  describe ".decode" do
    it "decodes newly issued tokens with kid" do
      token = described_class.encode(sample_payload)
      expect(described_class.decode(token).first["user_id"]).to eq(1)
    end

    it "decodes legacy RS256 tokens issued without a kid header" do
      legacy = JWT.encode({ user_id: 7, exp: 1.day.from_now.to_i }, rsa_private, "RS256")
      expect(described_class.decode(legacy).first["user_id"]).to eq(7)
    end

    it "rejects unknown kid and none/HS256 algorithm confusion tokens" do
      unknown_kid = JWT.encode({ user_id: 1, exp: 1.day.from_now.to_i }, rsa_private, "RS256", { kid: "unknown" })
      none_tok = JWT.encode({ user_id: 1, exp: 1.day.from_now.to_i }, nil, "none")
      hs_tok = JWT.encode({ user_id: 1, exp: 1.day.from_now.to_i }, rsa_public.to_pem, "HS256")
      expect { described_class.decode(unknown_kid) }.to raise_error(JWT::DecodeError)
      expect { described_class.decode(none_tok) }.to raise_error(JWT::DecodeError)
      expect { described_class.decode(hs_tok) }.to raise_error(JWT::DecodeError)
    end
  end

  describe "key rotation (JWKS + legacy fallback)" do
    let(:old_private) { OpenSSL::PKey::RSA.generate(2048) }
    let(:ec_private) { OpenSSL::PKey::EC.generate("prime256v1") }
    let(:ec_public) { OpenSSL::PKey.read(ec_private.public_to_pem) }

    it "verifies previous RS256 (with and without kid) and current ES256 tokens with per-key algorithm binding" do
      old_with_kid = JWT.encode({ user_id: 10, exp: 1.day.from_now.to_i }, old_private, "RS256", { kid: described_class.jwk_for(old_private).kid })
      old_no_kid = JWT.encode({ user_id: 11, exp: 1.day.from_now.to_i }, old_private, "RS256")

      allow(described_class).to receive_messages(
        private_key: ec_private,
        public_key: ec_public,
        previous_public_key: old_private.public_key
      )

      new_ec_tok = described_class.encode({ user_id: 12 })
      expect(JWT.decode(new_ec_tok, nil, false).last["alg"]).to eq("ES256")
      expect(described_class.decode(new_ec_tok).first["user_id"]).to eq(12)
      expect(described_class.decode(old_with_kid).first["user_id"]).to eq(10)
      expect(described_class.decode(old_no_kid).first["user_id"]).to eq(11)
    end

    it "rejects expired tokens signed with the previous key" do
      expired = JWT.encode({ user_id: 1, exp: 1.hour.ago.to_i }, old_private, "RS256", { kid: described_class.jwk_for(old_private).kid })
      allow(described_class).to receive(:previous_public_key).and_return(old_private.public_key)
      expect { described_class.decode(expired) }.to raise_error(JWT::ExpiredSignature)
    end

    it "loads raw or base64 PEM from JWT_PREVIOUS_PUBLIC_KEY and ignores missing/invalid keys" do
      allow(described_class).to receive(:previous_public_key).and_call_original
      allow(ENV).to receive(:[]).and_call_original

      allow(ENV).to receive(:[]).with("JWT_PREVIOUS_PUBLIC_KEY").and_return(Base64.strict_encode64(old_private.public_key.to_pem))
      expect(described_class.previous_public_key.to_pem).to eq(old_private.public_key.to_pem)

      allow(ENV).to receive(:[]).with("JWT_PREVIOUS_PUBLIC_KEY").and_return("not-a-valid-key")
      expect(described_class.previous_public_key).to be_nil
    end
  end

  describe ".algorithm_for" do
    it "rejects RSA keys shorter than 2048 bits and non-P-256 EC curves" do
      expect { described_class.algorithm_for(OpenSSL::PKey::RSA.generate(1024)) }.to raise_error(ArgumentError)
      expect { described_class.algorithm_for(OpenSSL::PKey::EC.generate("secp384r1")) }.to raise_error(ArgumentError)
    end
  end

  describe ".meta" do
    it "uses 2 weeks for remember_me true and 1 day for false" do
      allow(Time).to receive(:now).and_return(Time.zone.parse("2023-01-01 00:00:00"))
      expect(described_class.meta(true)[:exp]).to eq(2.weeks.from_now.to_i)
      expect(described_class.meta(false)[:exp]).to eq(1.day.from_now.to_i)
    end
  end

  describe ".public_jwks" do
    it "exports public key parameters only with kid, use, and alg" do
      jwks = described_class.public_jwks
      expect(jwks[:keys].size).to eq(1)
      key = jwks[:keys].first
      expect(key[:kid]).to eq(described_class.jwk_for(rsa_public).kid)
      expect(key[:alg]).to eq("RS256")
      expect(key[:use]).to eq("sig")
      %i[d p q dp dq qi].each { |priv| expect(key).not_to have_key(priv) }
    end
  end
end
