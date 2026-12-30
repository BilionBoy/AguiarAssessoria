# frozen_string_literal: true

# Retornos ao cliente (resposta 8).
module Retornos
  module_function

  def hora(valor) = valor.is_a?(String) ? Time.zone.parse(valor) : valor
  def quando(hora) = I18n.l(hora, format: '%d/%m/%Y %H:%M')
end
