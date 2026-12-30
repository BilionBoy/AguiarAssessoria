# frozen_string_literal: true

# Linha do fechamento: comissão de um contrato, desconto de estorno/adiantamento ou crédito de ajuste.
class EFechamentoItem < ApplicationRecord
  self.table_name = 'e_fechamento_itens'

  belongs_to :e_fechamento
  belongs_to :e_contrato, optional: true
  belongs_to :e_movimento_corretor, optional: true

  scope :pagos, -> { joins(:e_fechamento).where(e_fechamentos: { status: 'pago' }) }

  validates :tipo, inclusion: { in: %w[comissao estorno adiantamento credito] }
  validates :valor, numericality: { greater_than: 0 }

  def desconto? = EMovimentoCorretor::DESCONTOS.include?(tipo)
end
