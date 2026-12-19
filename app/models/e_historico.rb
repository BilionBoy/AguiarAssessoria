# frozen_string_literal: true

# Linha do tempo de solicitações e contratos (ADR-001 D-10). Nunca guarda CPF, senha ou dado bancário.
class EHistorico < ApplicationRecord
  belongs_to :registro, polymorphic: true
  belongs_to :user, optional: true

  scope :em_ordem, -> { order(:created_at, :id) }

  def self.registrar(registro, user, acao, descricao = nil)
    create!(registro: registro, user: user, acao: acao, descricao: descricao&.truncate(255))
  end
end
