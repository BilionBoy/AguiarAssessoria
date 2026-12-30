# frozen_string_literal: true

# Fechamento com um corretor: rascunho até o pagamento de verdade; depois de pago não muda (resposta 6).
class EFechamento < ApplicationRecord
  STATUS = { 'rascunho' => 'Rascunho', 'pago' => 'Pago' }.freeze

  belongs_to :e_empresa
  belongs_to :user
  belongs_to :criado_por, class_name: 'User', optional: true
  belongs_to :pago_por, class_name: 'User', optional: true
  has_many :itens, -> { order(:id) }, class_name: 'EFechamentoItem', dependent: :destroy
  has_one_attached :comprovante
  include AnexoSeguro
  anexo_seguro :comprovante

  scope :recentes, -> { order(created_at: :desc, id: :desc) }
  scope :rascunhos, -> { where(status: 'rascunho') }
  scope :pagos, -> { where(status: 'pago') }

  validates :status, inclusion: { in: STATUS.keys }
  validates :pago_em, presence: true, if: :pago?
  validate :liquido_nao_negativo

  def pago? = status == 'pago'
  def rascunho? = status == 'rascunho'
  def numero = format('%05d', id)
  def status_nome = STATUS[status]

  def recalcular_totais
    self.total_comissoes = itens.select { |i| i.tipo == 'comissao' }.sum(&:valor)
    self.total_creditos = itens.select { |i| i.tipo == 'credito' }.sum(&:valor)
    self.total_descontos = itens.select(&:desconto?).sum(&:valor)
    self.total_liquido = total_comissoes + total_creditos - total_descontos
  end

  private

  def liquido_nao_negativo
    errors.add(:base, 'Os descontos passam do que há para pagar: diminua o valor descontado') if total_liquido.to_d.negative?
  end
end
