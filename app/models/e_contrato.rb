# frozen_string_literal: true

class EContrato < ApplicationRecord
  include ValorMonetario
  include DataPlausivel

  belongs_to :e_empresa
  belongs_to :e_cliente
  belongs_to :g_margem_tipo, optional: true
  belongs_to :g_banco
  belongs_to :g_status_contrato
  belongs_to :g_tipo_operacao
  belongs_to :g_orgao
  belongs_to :user, class_name: 'User', foreign_key: 'user_id'
  belongs_to :digitador, class_name: 'User', optional: true
  belongs_to :status_atualizado_por, class_name: 'User', optional: true
  has_one :e_operacao, class_name: 'EOperacao', dependent: :nullify
  has_many :historicos, -> { em_ordem }, class_name: 'EHistorico', as: :registro, dependent: :destroy

  has_one_attached :capa_proposta

  # Quem salvou agora, para a linha do tempo.
  attr_accessor :alterado_por

  valor_monetario :valor_total, :valor_parcela, :valor_comissao

  scope :recentes_primeiro, -> { order(created_at: :desc, id: :desc) }
  scope :pagos, -> { where(g_status_contrato_id: GStatusContrato.where(codigo: GStatusContrato::PAGO).select(:id)) }
  scope :em_andamento, lambda {
    where.not(g_status_contrato_id: GStatusContrato.where(codigo: GStatusContrato::FINAIS).select(:id))
  }

  validates :quantidade_parcelas, presence: true, numericality: { only_integer: true, greater_than: 0 }
  validates :numero_contrato,     presence: true
  validates :valor_total,         presence: true, numericality: { greater_than: 0 }
  validates :valor_parcela,       presence: true, numericality: { greater_than: 0 }
  validates :valor_comissao,      numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  # Proposta em andamento não tem pagamento; a data só é exigida ao marcar Pago (Dossiê OP-09).
  validates :data_pagamento,      presence: { message: 'é obrigatória quando o status é Pago' }, if: :pago?
  validates :data_cadastro,       presence: true
  data_plausivel :data_cadastro, :data_digitacao
  data_plausivel :data_pagamento, ate_hoje: true

  # Só Pago tem data de pagamento; se o status sai de Pago, a data sai e fica registrada no histórico (MAN-03).
  before_validation :retirar_pagamento_se_nao_pago
  after_save :registrar_pagamento_retirado

  def pago?
    g_status_contrato&.pago?
  end

  def corretor
    user
  end

  private

  def retirar_pagamento_se_nao_pago
    return if pago? || data_pagamento.blank?

    @pagamento_retirado = data_pagamento_in_database if persisted? && data_pagamento_in_database.present?
    self.data_pagamento = nil
  end

  def registrar_pagamento_retirado
    return unless @pagamento_retirado

    quem = alterado_por ? " (#{alterado_por.primeiro_nome})" : ''
    EHistorico.registrar(self, alterado_por, 'pagamento_retirado',
                         "Status #{g_status_contrato&.descricao}: pagamento de #{@pagamento_retirado.strftime('%d/%m/%Y')} retirado#{quem}")
    @pagamento_retirado = nil
  end
end
