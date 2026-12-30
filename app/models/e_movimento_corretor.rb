# frozen_string_literal: true

# Estorno, adiantamento ou crédito de ajuste do corretor, com saldo que o gerente desconta quando quiser (respostas 5 e 7).
class EMovimentoCorretor < ApplicationRecord
  self.table_name = 'e_movimentos_corretor'
  include ValorMonetario
  include DataPlausivel

  TIPOS = { 'estorno' => 'Estorno', 'adiantamento' => 'Adiantamento', 'credito' => 'Crédito de ajuste' }.freeze
  DESCONTOS = %w[estorno adiantamento].freeze

  belongs_to :e_empresa
  belongs_to :user
  belongs_to :e_contrato, optional: true
  belongs_to :criado_por, class_name: 'User', optional: true
  has_many :fechamento_itens, class_name: 'EFechamentoItem', foreign_key: :e_movimento_corretor_id, dependent: :restrict_with_error
  has_one_attached :comprovante
  include AnexoSeguro
  anexo_seguro :comprovante

  valor_monetario :valor

  scope :ativos, -> { where(cancelado_em: nil) }
  scope :em_ordem, -> { order(:data, :id) }

  validates :tipo, inclusion: { in: TIPOS.keys }
  validates :valor, presence: true, numericality: { greater_than: 0 }
  validates :data, presence: true
  validates :e_contrato, presence: { message: 'é obrigatório no estorno' }, if: :estorno?
  validate :contrato_do_corretor, :estorno_ate_o_que_foi_pago, :sem_lancamento_repetido, on: :create
  data_plausivel :data, ate_hoje: true

  def estorno? = tipo == 'estorno'
  def desconto? = DESCONTOS.include?(tipo)
  def tipo_nome = TIPOS[tipo]

  # Quanto já entrou em fechamento (rascunho ou pago) e quanto falta.
  def usado = fechamento_itens.joins(:e_fechamento).where.not(e_fechamentos: { status: 'cancelado' }).sum(:valor)
  def saldo = valor - usado

  def descricao
    base = estorno? ? "Estorno do contrato #{e_contrato&.numero_contrato}" : tipo_nome
    [base, observacao.presence].compact.join(' · ')
  end

  private

  def contrato_do_corretor
    return unless e_contrato && e_contrato.user_id != user_id

    errors.add(:e_contrato, 'é de outro corretor')
  end

  # Só se estorna o que o corretor recebeu; se ainda não foi repassado, ajuste a comissão na ficha.
  def estorno_ate_o_que_foi_pago
    return unless estorno? && e_contrato && valor

    pago = e_contrato.fechamento_itens.pagos.where(tipo: 'comissao').sum(:valor)
    return errors.add(:base, 'Este contrato ainda não foi repassado ao corretor: ajuste a comissão da promotora na ficha, sem estorno') if pago.zero?

    ja = EMovimentoCorretor.ativos.where(tipo: 'estorno', e_contrato_id: e_contrato_id).sum(:valor)
    errors.add(:valor, "passa do que foi repassado (#{ActiveSupport::NumberHelper.number_to_currency(pago - ja, unit: 'R$ ', separator: ',', delimiter: '.')} disponível)") if valor > pago - ja
  end

  def sem_lancamento_repetido
    repetido = EMovimentoCorretor.ativos.where(user_id: user_id, tipo: tipo, valor: valor, data: data, e_contrato_id: e_contrato_id).exists?
    errors.add(:base, 'Já existe um lançamento igual (mesmo corretor, tipo, valor e data)') if repetido
  end
end
