# frozen_string_literal: true

# Promotora que paga a comissão ao escritório; inativa some das listas mas guarda o histórico (Fase 2, resposta 4).
class GPromotora < ApplicationRecord
  CATALOGO = %w[Credfranco Bevi Vallen].freeze

  has_many :e_contratos, dependent: :restrict_with_error

  scope :na_ordem, -> { order(:nome) }
  scope :ativas, -> { where(ativa: true) }
  scope :para_escolha, ->(atual_id = nil) { where(ativa: true).or(where(id: atual_id)).na_ordem }

  validates :nome, presence: true, uniqueness: { case_sensitive: false }
end
