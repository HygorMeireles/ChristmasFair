class Receipt < ApplicationRecord
  ALLOWED_CONTENT_TYPES = %w[
    application/pdf
    image/jpeg
    image/png
    image/webp
    image/heic
    image/heif
  ].freeze
  MAX_FILE_SIZE = 10.megabytes

  has_one_attached :file
  has_many :expenses, dependent: :nullify, inverse_of: :receipt

  validates :issued_on, presence: true
  validates :merchant_name, length: { maximum: 120 }
  validates :notes, length: { maximum: 500 }
  validate :acceptable_file

  scope :recent_first, -> { order(issued_on: :desc, created_at: :desc) }

  def display_name
    merchant_name.presence || I18n.t("receipts.unnamed")
  end

  private

  def acceptable_file
    unless file.attached?
      errors.add(:file, :blank)
      return
    end

    errors.add(:file, :too_large) if file.blob.byte_size > MAX_FILE_SIZE
    errors.add(:file, :invalid_type) unless ALLOWED_CONTENT_TYPES.include?(file.blob.content_type)
  end
end
