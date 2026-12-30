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
  belongs_to :g_promotora, optional: true
  has_many :fechamento_itens, class_name: 'EFechamentoItem', dependent: :restrict_with_error
  has_many :pendencias_bancarias, -> { recentes }, class_name: 'EPendenciaBancaria', dependent: :destroy
  has_many :movimentos_corretor, class_name: 'EMovimentoCorretor', dependent: :restrict_with_error
  has_one :e_operacao, class_name: 'EOperacao', dependent: :nullify
  has_many :historicos, -> { em_ordem }, class_name: 'EHistorico', as: :registro, dependent: :destroy

  has_one_attached :capa_proposta
  include AnexoSeguro
  anexo_seguro :capa_proposta

  # Quem salvou agora, para a linha do tempo.
  attr_accessor :alterado_por

  valor_monetario :valor_total, :valor_parcela, :valor_comissao, :percentual_repasse

  # Campos que só a gestão financeira mexe; a comissão do corretor é sempre calculada.
  CAMPOS_FINANCEIROS = %w[valor_comissao g_promotora_id comissao_recebida_em].freeze
  CAMPOS_CALCULADOS = %w[comissao_corretor].freeze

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
  validates :percentual_repasse,  numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 100 }, allow_nil: true
  validate :repasse_travado_depois_de_pago
  validate :corretor_da_mesma_empresa
  # Proposta em andamento não tem pagamento; a data só é exigida ao marcar Pago (Dossiê OP-09).
  validates :data_pagamento,      presence: { message: 'é obrigatória quando o status é Pago' }, if: :pago?
  validates :data_cadastro,       presence: true
  data_plausivel :data_cadastro, :data_digitacao
  data_plausivel :data_pagamento, :comissao_recebida_em, ate_hoje: true

  # Só Pago tem data de pagamento; se o status sai de Pago, a data sai e fica registrada no histórico (MAN-03).
  before_validation :retirar_pagamento_se_nao_pago
  after_save :registrar_pagamento_retirado
  before_save :calcular_comissao_corretor
  after_save :registrar_mudanca_de_repasse

  def pago?
    g_status_contrato&.pago?
  end

  def corretor
    user
  end

  # Quem é admin/gerente ou não recebe sobre vendas próprias não tem repasse individual (resposta 1).
  def sem_repasse?
    user.nil? || user.gestao? || !user.recebe_comissao_propria?
  end

  # Comissão desconhecida fica "aguardando"; zero informado é outra coisa.
  def comissao_aguardando? = valor_comissao.nil?
  def comissao_recebida? = valor_comissao.present? && comissao_recebida_em.present?
  def taxa_promotora = Comissoes::Calcular.taxa(valor_comissao, valor_total)
  def taxa_efetiva = Comissoes::Calcular.taxa(comissao_corretor, valor_total)

  # Depois que o repasse foi pago ao corretor, o cálculo original não muda; ajuste vai à parte.
  def repasse_pago?
    fechamento_itens.pagos.where(tipo: 'comissao').exists?
  end

  # Comissão que já pode entrar num fechamento: recebida da promotora, com valor e ainda não usada.
  scope :elegiveis_para_fechamento, lambda {
    where.not(comissao_recebida_em: nil).where('comissao_corretor > 0')
         .where.not(id: EFechamentoItem.where(tipo: 'comissao').where.not(e_contrato_id: nil).select(:e_contrato_id))
  }

  def self.campos_editaveis(usuario)
    nomes = column_names - %w[deleted_at created_by updated_by e_empresa_id] - CAMPOS_CALCULADOS
    nomes -= CAMPOS_FINANCEIROS unless usuario.ve_comissao_promotora_efetivo?
    nomes -= %w[user_id] unless usuario.operador?
    nomes.map(&:to_sym) + [:capa_proposta]
  end

  private

  def retirar_pagamento_se_nao_pago
    return if pago? || data_pagamento.blank?

    @pagamento_retirado = data_pagamento_in_database if persisted? && data_pagamento_in_database.present?
    self.data_pagamento = nil
  end

  def calcular_comissao_corretor
    return if repasse_pago?

    self.comissao_corretor = sem_repasse? ? nil : Comissoes::Calcular.corretor(valor_comissao, percentual_repasse)
  end

  def corretor_da_mesma_empresa
    errors.add(:user_id, 'precisa ser da mesma empresa') if user && e_empresa_id && user.e_empresa_id != e_empresa_id
  end

  def repasse_travado_depois_de_pago
    return unless persisted? && repasse_pago?
    return unless (changed & %w[valor_comissao percentual_repasse user_id]).any?

    errors.add(:base, 'O repasse deste contrato já foi pago ao corretor: registre o ajuste à parte, no financeiro')
  end

  def registrar_mudanca_de_repasse
    return unless saved_change_to_percentual_repasse? && percentual_repasse_before_last_save.present?

    quem = alterado_por ? " (#{alterado_por.primeiro_nome})" : ''
    de = ActiveSupport::NumberHelper.number_to_percentage(percentual_repasse_before_last_save, precision: 2, strip_insignificant_zeros: true)
    para = ActiveSupport::NumberHelper.number_to_percentage(percentual_repasse, precision: 2, strip_insignificant_zeros: true)
    EHistorico.registrar(self, alterado_por, 'repasse', "Repasse ao corretor: #{de} → #{para}#{quem}")
  end

  def registrar_pagamento_retirado
    return unless @pagamento_retirado

    quem = alterado_por ? " (#{alterado_por.primeiro_nome})" : ''
    EHistorico.registrar(self, alterado_por, 'pagamento_retirado',
                         "Status #{g_status_contrato&.descricao}: pagamento de #{@pagamento_retirado.strftime('%d/%m/%Y')} retirado#{quem}")
    @pagamento_retirado = nil
  end
end
