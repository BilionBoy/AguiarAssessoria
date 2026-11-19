# frozen_string_literal: true

# Tipo de operação da proposta. A lista e a ordem vêm do escritório (solicitação nº 001/2026).
class GTipoOperacao < ApplicationRecord
  CATALOGO = {
    'novo' => 'Novo',
    'refinanciamento' => 'Refinanciamento',
    'cartao_consignado' => 'Cartão Consignado',
    'cartao_beneficio' => 'Cartão Benefício',
    'portabilidade' => 'Portabilidade',
    'refin_portabilidade' => 'Refin. Portabilidade',
    'saque_cartao' => 'Saque Cartão',
    'antecipacao_13' => 'Antecipação 13° Salário'
  }.freeze

  scope :na_ordem, -> { in_order_of(:codigo, CATALOGO.keys, filter: false).order(:descricao) }

  validates :descricao, presence: true
  validates :codigo, uniqueness: true, allow_nil: true
end
