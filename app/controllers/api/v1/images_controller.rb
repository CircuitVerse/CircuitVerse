# frozen_string_literal: true

class Api::V1::ImagesController < Api::V1::BaseController
  skip_before_action :verify_authenticity_token, raise: false
  after_action :verify_authorized, except: :create

  ALLOWED_CONTENT_TYPES = %w[
    image/jpeg image/png image/gif image/webp image/bmp image/avif
  ].freeze

  def create
    unless params[:image].is_a?(ActionDispatch::Http::UploadedFile)
      return api_error(status: 400, errors: "No image provided")
    end

    detected_type = Marcel::MimeType.for(params[:image])

    unless ALLOWED_CONTENT_TYPES.include?(detected_type)
      return api_error(status: 400, errors: "Only JPEG, PNG, GIF, WEBP, BMP and AVIF images are allowed")
    end

    if params[:image].size > 5.megabytes
      return api_error(status: 400, errors: "Image size must be less than 5MB")
    end

    blob = ActiveStorage::Blob.create_and_upload!(
      io: params[:image],
      filename: params[:image].original_filename,
      content_type: detected_type
    )

    render json: { url: url_for(blob) }, status: :ok
  end
end