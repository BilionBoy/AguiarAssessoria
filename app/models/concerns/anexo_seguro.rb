# frozen_string_literal: true

# Anexo só foto ou PDF, até 10 MB por arquivo; a mensagem diz qual arquivo passou.
module AnexoSeguro
  extend ActiveSupport::Concern

  LIMITE = 10.megabytes
  TIPOS = %w[image/jpeg image/png image/webp image/heic image/heif application/pdf].freeze

  class_methods do
    def anexo_seguro(*campos)
      validate { campos.each { |c| conferir_anexos(c) } }
    end
  end

  private

  def conferir_anexos(campo)
    Array(public_send(campo).attachments).each do |a|
      next unless a.new_record? || a.blob&.new_record?

      nome = a.filename.to_s
      errors.add(campo, "#{nome}: arquivo maior que 10 MB") if a.byte_size.to_i > LIMITE
      errors.add(campo, "#{nome}: envie foto (JPG, PNG) ou PDF") unless TIPOS.include?(a.content_type)
    end
  end
end
