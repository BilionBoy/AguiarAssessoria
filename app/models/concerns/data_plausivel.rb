# frozen_string_literal: true

# Barra datas impossíveis (31/02, ano 20000): só aceita de 1900 a 2100; nascimento e pagamento não ficam no futuro (MAN-01).
module DataPlausivel
  extend ActiveSupport::Concern

  MINIMA = Date.new(1900, 1, 1)
  MAXIMA = Date.new(2100, 12, 31)

  class_methods do
    def data_plausivel(*campos, ate_hoje: false)
      validate do
        campos.each do |campo|
          valor = public_send(campo)
          bruto = read_attribute_before_type_cast(campo)
          if valor.blank? && bruto.is_a?(String) && bruto.strip.present?
            texto = bruto.strip.sub(/\A(\d{4})-(\d{2})-(\d{2})\z/, '\\3/\\2/\\1')
            errors.add(campo, "inválida (#{texto}): esse dia não existe no calendário")
            next
          end
          next if valor.blank?

          data = valor.to_date
          if data < MINIMA || data > MAXIMA
            errors.add(campo, "fora do normal (#{data.strftime('%d/%m/%Y')}): confira o dia, o mês e o ano")
          elsif ate_hoje && data > Date.current
            errors.add(campo, 'não pode ser uma data futura')
          end
        end
      end
    end
  end
end
