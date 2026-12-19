# frozen_string_literal: true

# Uma linha do pedido de digitação; vira contrato quando o operador informa a proposta (Dossiê OP-08).
class EOperacao < ApplicationRecord
  include ValorMonetario

  STATUS = {
    'aguardando' => 'Aguardando digitação',
    'com_pendencia' => 'Com pendência',
    'digitada' => 'Digitada',
    'cancelada' => 'Cancelada'
  }.freeze

  belongs_to :e_solicitacao, inverse_of: :operacoes
  belongs_to :e_oferta, optional: true
  belongs_to :g_orgao, optional: true
  belongs_to :g_tipo_operacao, optional: true
  belongs_to :g_banco, optional: true
  belongs_to :e_contrato, optional: true
  has_many :pendencias, class_name: 'EPendencia', dependent: :nullify

  valor_monetario :valor_parcela, :valor_liberado

  validates :status, inclusion: { in: STATUS.keys }
  validates :prazo, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true

  scope :pendentes_de_digitar, -> { where(status: %w[aguardando com_pendencia]) }

  def status_nome = STATUS[status]
  def finalizada? = %w[digitada cancelada].include?(status)

  def resumo
    h = ApplicationController.helpers
    partes = [g_banco&.nome_fantasia, g_tipo_operacao&.descricao]
    partes << "#{prazo}x #{h.moeda(valor_parcela)}" if prazo && valor_parcela
    partes << h.moeda(valor_liberado) if valor_liberado
    partes.compact.join(' | ')
  end
end
