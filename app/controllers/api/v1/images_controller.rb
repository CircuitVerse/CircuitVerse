# frozen_string_literal: true

class Api::V1::ImagesController < Api::V1::BaseController
  skip_before_action :verify_authenticity_token, raise: false
  after_action :verify_authorized, except: :create

  def create
    if params[:image].blank?
      return api_error(status: 400, errors: "No image provided")
    end

    blob = ActiveStorage::Blob.create_and_upload!(
      io: params[:image],
      filename: params[:image].original_filename,
      content_type: params[:image].content_type
    )

    render json: { url: url_for(blob) }, status: :ok
  end
end
