# frozen_string_literal: true

# Pedido de simulação ou digitação do vendedor para a fila dos operadores (Dossiê OP-01 a OP-08).
class ESolicitacao < ApplicationRecord
  include ValorMonetario

  SIMULACAO = 'simulacao'
  DIGITACAO = 'digitacao'
  TIPOS = { SIMULACAO => 'Simulação', DIGITACAO => 'Digitação' }.freeze

  STATUS = {
    'aguardando' => 'Aguardando',
    'em_atendimento' => 'Em atendimento',
    'aguardando_correcao' => 'Aguardando correção',
    'respondida' => 'Respondida',
    'digitada' => 'Digitada',
    'cancelada' => 'Cancelada'
  }.freeze
  ABERTOS = %w[aguardando em_atendimento aguardando_correcao].freeze

  # Situação comercial opcional, independente do status da fila (resposta 10).
  CLASSIFICACOES = {
    'em_negociacao' => 'Em negociação', 'aguardando_cliente' => 'Aguardando cliente', 'oferecer_depois' => 'Oferecer depois',
    'sem_retorno' => 'Sem retorno', 'fechou_negocio' => 'Fechou negócio', 'sem_interesse' => 'Sem interesse'
  }.freeze

  PRIORIDADES = { 1 => 'Presencial', 2 => 'Digitação', 3 => 'Simulação' }.freeze
  # Recortes da fila abertos pelos atalhos da Home (VIS-03).
  RECORTES_FILA = { 'presenciais' => 'Presenciais', 'digitacoes' => 'Digitações', 'simulacoes' => 'Simulações', 'minhas' => 'Comigo' }.freeze

  belongs_to :e_empresa
  belongs_to :e_cliente
  belongs_to :g_orgao, optional: true
  belongs_to :vendedor, class_name: 'User'
  belongs_to :operador, class_name: 'User', optional: true
  belongs_to :origem, class_name: 'ESolicitacao', optional: true
  belongs_to :e_lote, optional: true

  has_many :vinculos, class_name: 'ESolicitacaoVinculo', dependent: :destroy, inverse_of: :e_solicitacao
  # Ordem fixa pela criação: "Operação 2" continua sendo a 2 depois de digitada (MAN-02).
  has_many :ofertas, -> { order(:id) }, class_name: 'EOferta', dependent: :destroy, inverse_of: :e_solicitacao
  has_many :operacoes, -> { order(:id) }, class_name: 'EOperacao', dependent: :destroy, inverse_of: :e_solicitacao
  has_many :pendencias, class_name: 'EPendencia', dependent: :destroy
  has_many :historicos, -> { em_ordem }, class_name: 'EHistorico', as: :registro, dependent: :destroy
  has_many :retornos, -> { na_agenda }, class_name: 'ERetorno', dependent: :destroy
  has_many :derivadas, class_name: 'ESolicitacao', foreign_key: :origem_id, dependent: :nullify, inverse_of: :origem
  has_and_belongs_to_many :g_bancos, join_table: :e_solicitacoes_g_bancos

  has_one_attached :contracheque
  has_many_attached :anexos_resposta
  include AnexoSeguro
  anexo_seguro :contracheque, :anexos_resposta

  accepts_nested_attributes_for :vinculos, allow_destroy: true, reject_if: :vinculo_vazio?
  accepts_nested_attributes_for :operacoes, allow_destroy: true, reject_if: :operacao_vazia?

  before_validation :definir_prioridade
  before_validation :descartar_campos_do_outro_tipo, on: :create
  before_validation -> { self.entrou_na_fila_em ||= Time.current }

  validates :tipo, inclusion: { in: TIPOS.keys }
  validates :status, inclusion: { in: STATUS.keys }
  validates :g_orgao, presence: true
  validates :classificacao, inclusion: { in: CLASSIFICACOES.keys }, allow_nil: true
  validate :campos_do_convenio, on: :create
  validate :ao_menos_uma_operacao, on: :create, if: :digitacao?

  scope :abertas, -> { where(status: ABERTOS) }
  scope :na_ordem_da_fila, -> { order(:prioridade, :entrou_na_fila_em, :id) }
  scope :recentes_primeiro, -> { order(created_at: :desc, id: :desc) }
  scope :livres, -> { where(status: 'aguardando', operador_id: nil) }
  scope :do_vendedor, ->(user) { where(vendedor_id: user.id) }

  def self.visiveis_para(user)
    base = where(e_empresa_id: user.e_empresa_id)
    user.operador? ? base : base.do_vendedor(user)
  end

  def simulacao? = tipo == SIMULACAO
  def digitacao? = tipo == DIGITACAO
  def aberta? = ABERTOS.include?(status)
  def digitada? = status == 'digitada'
  def livre? = status == 'aguardando' && operador_id.nil?
  def numero = format('%05d', id.to_i)
  def tipo_nome = TIPOS[tipo]
  def status_nome = STATUS[status]
  def classificacao_nome = CLASSIFICACOES[classificacao]
  def acompanha?(user) = user.e_empresa_id == e_empresa_id && (user.gestao? || vendedor_id == user.id)
  def prioridade_nome = presencial? && simulacao? ? 'Presencial' : PRIORIDADES[prioridade]
  def campos = Solicitacoes::CamposPorConvenio.para(g_orgao)
  def pendencia_aberta = pendencias.detect(&:aberta?)

  private

  def definir_prioridade
    self.presencial = false unless simulacao?
    self.prioridade = if presencial? then 1
                      elsif digitacao? then 2
                      else 3
                      end
  end

  def vinculo_vazio?(attrs)
    attrs.except('_destroy', 'id').values.all?(&:blank?)
  end

  def operacao_vazia?(attrs)
    attrs.slice('g_tipo_operacao_id', 'g_banco_id', 'valor_liberado', 'valor_parcela', 'prazo').values.all?(&:blank?)
  end

  def campos_do_convenio
    return if g_orgao.blank? || digitacao?

    Solicitacoes::CamposPorConvenio.validar(self)
  end

  def ao_menos_uma_operacao
    validas = operacoes.reject(&:marked_for_destruction?)
    return errors.add(:base, 'Informe ao menos uma operação para digitar') if validas.empty?

    validas.each.with_index(1) do |op, i|
      errors.add(:base, "Operação #{i}: escolha o tipo de operação") if op.g_tipo_operacao_id.blank?
      errors.add(:base, "Operação #{i}: escolha o banco") if op.g_banco_id.blank?
    end
  end

  # Simulação não leva operações; digitação não leva margens, bancos autorizados nem "presencial".
  def descartar_campos_do_outro_tipo
    if simulacao?
      operacoes.each(&:mark_for_destruction)
    else
      vinculos.each(&:mark_for_destruction)
      self.g_bancos = []
    end
  end
end
