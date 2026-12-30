# frozen_string_literal: true

# Uma linha do lote: pronta, enviada ou com o motivo de não ter ido.
class ELoteItem < ApplicationRecord
  self.table_name = 'e_lote_itens'

  STATUS = {
    'pronto' => 'Pronto', 'falta_dado' => 'Falta dado', 'ja_aberto' => 'Já tem pedido aberto',
    'invalido' => 'CPF inválido', 'erro' => 'Não foi', 'enviado' => 'Na fila'
  }.freeze

  belongs_to :e_lote, inverse_of: :itens
  belongs_to :e_solicitacao, optional: true

  validates :status, inclusion: { in: STATUS.keys }

  def status_nome = STATUS[status]
  def enviado? = status == 'enviado'
  def corrigivel? = %w[falta_dado erro].include?(status)
  def cpf_formatado = DocumentoPessoal.cpf_formatado(cpf)
end
