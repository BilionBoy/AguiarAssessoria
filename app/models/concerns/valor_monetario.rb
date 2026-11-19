# frozen_string_literal: true

# Aceita valor em reais do jeito que a tela manda ("R$ 10.000,00", "10000,5") e grava o número certo.
# Sem isso o Rails lia "8.680,27" como 8,68.
module ValorMonetario
  extend ActiveSupport::Concern

  def self.parse(valor)
    return valor if valor.nil? || valor.is_a?(Numeric)

    texto = valor.to_s.gsub(/[^\d,.-]/, '')
    return nil if texto.blank?

    texto.include?(',') ? texto.delete('.').tr(',', '.') : texto
  end

  class_methods do
    def valor_monetario(*campos)
      campos.each do |campo|
        define_method(:"#{campo}=") { |valor| super(ValorMonetario.parse(valor)) }
      end
    end
  end
end
