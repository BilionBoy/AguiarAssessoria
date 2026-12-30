# frozen_string_literal: true

# Lote de CPFs colados de uma vez; cada válido vira um pedido próprio ligado ao lote (resposta 12).
class ELote < ApplicationRecord
  belongs_to :e_empresa
  belongs_to :vendedor, class_name: 'User'
  belongs_to :g_orgao
  has_many :itens, -> { order(:linha) }, class_name: 'ELoteItem', dependent: :destroy, inverse_of: :e_lote
  has_many :solicitacoes, class_name: 'ESolicitacao', dependent: :nullify

  scope :recentes, -> { order(created_at: :desc, id: :desc) }

  def self.visiveis_para(user)
    base = where(e_empresa_id: user.e_empresa_id)
    user.gestao? ? base : base.where(vendedor_id: user.id)
  end

  def numero = format('%04d', id.to_i)
  def contagem = itens.unscope(:order).group(:status).count
end
