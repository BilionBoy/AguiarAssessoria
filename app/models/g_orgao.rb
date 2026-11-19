# frozen_string_literal: true

# Convênio do cliente e da proposta. A lista e a ordem vêm do escritório (solicitação nº 001/2026).
class GOrgao < ApplicationRecord
  GOV_RO = 'gov_ro'
  INSS = 'inss'
  FEDERAL = 'federal'

  CATALOGO = {
    GOV_RO => 'Gov. RO',
    INSS => 'INSS',
    FEDERAL => 'Federal',
    'pref_pvh' => 'Pref. PVH',
    'ipam_pvh' => 'IPAM PVH',
    'antecipacao_fgts' => 'Antecipação FGTS',
    'credito_trabalhador' => 'Crédito do Trabalhador',
    'outros' => 'Outros'
  }.freeze

  scope :na_ordem, -> { in_order_of(:codigo, CATALOGO.keys, filter: false).order(:descricao) }

  validates :descricao, presence: true, uniqueness: true
  validates :codigo, uniqueness: true, allow_nil: true
end
