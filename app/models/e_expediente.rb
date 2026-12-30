# frozen_string_literal: true

# Horário normal do escritório; o som e os avisos respeitam, a fila recebe 24h (resposta 15).
class EExpediente < ApplicationRecord
  HORA = /\A([01]\d|2[0-3]):[0-5]\d\z/

  belongs_to :e_empresa

  validates :hora_inicio, :hora_fim, format: { with: HORA, message: 'use o formato 08:00' }
  validate { errors.add(:base, 'O fim precisa ser depois do início') if hora_fim.to_s <= hora_inicio.to_s }

  def self.da_empresa(empresa_id) = find_or_initialize_by(e_empresa_id: empresa_id)
end
