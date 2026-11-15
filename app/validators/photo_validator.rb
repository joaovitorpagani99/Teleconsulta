class PhotoValidator < ActiveModel::EachValidator
  CONTENT_TYPES = %w[image/jpeg image/png image/webp].freeze
  MAX_SIZE = 2.megabytes
  private_constant :CONTENT_TYPES, :MAX_SIZE

  def validate_each(record, attribute, value)
    return unless value.attached?

    record.errors.add(attribute, :photo_content_type) unless CONTENT_TYPES.include?(value.blob.content_type)
    record.errors.add(attribute, :photo_too_large) if value.blob.byte_size > MAX_SIZE
  end
end
