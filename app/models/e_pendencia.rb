# frozen_string_literal: true

# Correção pedida pelo operador e devolvida pelo vendedor no mesmo pedido (Dossiê OP-07).
class EPendencia < ApplicationRecord
  MOTIVOS = {
    'documento' => 'Documento ilegível ou ausente',
    'cadastro' => 'Cadastro',
    'dados_bancarios' => 'Dados bancários',
    'operacao_divergente' => 'Operação divergente',
    'assinatura' => 'Assinatura',
    'outros' => 'Outros'
  }.freeze

  belongs_to :e_solicitacao
  belongs_to :e_operacao, optional: true
  belongs_to :e_contrato, optional: true
  belongs_to :solicitada_por, class_name: 'User'
  belongs_to :respondida_por, class_name: 'User', optional: true

  has_many_attached :anexos
  include AnexoSeguro
  anexo_seguro :anexos

  validates :motivo, inclusion: { in: MOTIVOS.keys }
  validates :status, inclusion: { in: %w[aberta respondida cancelada] }

  scope :abertas, -> { where(status: 'aberta') }

  def aberta? = status == 'aberta'
  def motivo_nome = MOTIVOS[motivo]
end
