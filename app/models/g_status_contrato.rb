# frozen_string_literal: true

# Status da proposta/contrato. Lista do Dossiê OP-09; os antigos continuam para não mexer no que já existe.
class GStatusContrato < ApplicationRecord
  PAGO = 'pago'
  FINAIS = %w[pago reprovado cancelado].freeze

  CATALOGO = {
    'em_analise' => 'Em análise',
    'aguardando_assinatura' => 'Aguardando assinatura',
    'com_pendencia' => 'Com pendência',
    'aguardando_pagamento' => 'Aguardando pagamento',
    PAGO => 'Pago',
    'reprovado' => 'Reprovado',
    'cancelado' => 'Cancelado',
    'pendente' => 'Pendente',
    'aprovado' => 'Aprovado'
  }.freeze

  scope :na_ordem, -> { in_order_of(:codigo, CATALOGO.keys, filter: false).order(:descricao) }

  validates :descricao, presence: true
  validates :codigo, uniqueness: true, allow_nil: true

  def self.ids_pago = all.select(&:pago?).map(&:id)

  def pago?
    codigo == PAGO || (codigo.nil? && descricao.to_s.strip.casecmp?('pago'))
  end
end
