# frozen_string_literal: true

# Pendência do banco num contrato já digitado; não trava outros contratos e é separada da correção antes da digitação (resposta 14).
class EPendenciaBancaria < ApplicationRecord
  self.table_name = 'e_pendencias_bancarias'

  MOTIVOS = {
    'documento' => 'Documento pendente', 'assinatura' => 'Assinatura ou formalização', 'biometria' => 'Selfie ou biometria',
    'conta' => 'Conta para crédito', 'margem' => 'Margem ou averbação', 'outros' => 'Outros'
  }.freeze
  LADOS = { 'cliente' => 'Com o cliente', 'banco' => 'Com o banco' }.freeze
  STATUS = { 'aberta' => 'Aberta', 'respondida' => 'Respondida', 'resolvida' => 'Resolvida' }.freeze

  belongs_to :e_empresa
  belongs_to :e_contrato
  belongs_to :aberta_por, class_name: 'User'
  belongs_to :responsavel, class_name: 'User'
  belongs_to :resolvida_por, class_name: 'User', optional: true
  has_many_attached :anexos
  include AnexoSeguro
  anexo_seguro :anexos

  validates :status, inclusion: { in: STATUS.keys }
  validate :campos_obrigatorios

  scope :em_aberto, -> { where(status: %w[aberta respondida]) }
  scope :recentes, -> { order(created_at: :desc, id: :desc) }

  # A operação vê todas da empresa; o corretor só as que estão com ele.
  def self.visiveis_para(user)
    base = where(e_empresa_id: user.e_empresa_id)
    user.operador? ? base : base.where(responsavel_id: user.id)
  end

  def em_aberto? = status != 'resolvida'
  def motivo_nome = MOTIVOS[motivo]
  def lado_nome = LADOS[lado]
  def status_nome = STATUS[status]
  def pode_responder?(user) = em_aberto? && (responsavel_id == user.id || user.gestao?)
  def pode_resolver?(user) = em_aberto? && user.operador? && user.e_empresa_id == e_empresa_id

  private

  def campos_obrigatorios
    errors.add(:base, 'Escolha o motivo') unless MOTIVOS.key?(motivo)
    errors.add(:base, 'Diga quem resolve: cliente ou banco') unless LADOS.key?(lado)
    errors.add(:base, 'Descreva o que o banco pediu') if detalhe.blank?
  end
end
