# frozen_string_literal: true

# Horário estendido por um período, ex.: aumento de margem; acaba sozinho no fim da validade (resposta 15).
class EModoEspecial < ApplicationRecord
  self.table_name = 'e_modos_especiais'

  belongs_to :e_empresa
  belongs_to :criado_por, class_name: 'User'
  belongs_to :encerrado_por, class_name: 'User', optional: true

  validates :motivo, presence: { message: 'é obrigatório' }
  validates :hora_inicio, :hora_fim, format: { with: EExpediente::HORA, message: 'use o formato 08:00' }
  validates :inicio_em, :fim_em, presence: true
  validate { errors.add(:base, 'O fim do horário precisa ser depois do início') if hora_fim.to_s <= hora_inicio.to_s }
  validate { errors.add(:base, 'A validade precisa terminar depois de começar') if inicio_em && fim_em && fim_em <= inicio_em }

  scope :vigentes, ->(agora = Time.current) { where(encerrado_em: nil).where(inicio_em: ..agora, fim_em: agora..) }
  scope :recentes, -> { order(inicio_em: :desc, id: :desc) }

  def vigente?(agora = Time.current) = encerrado_em.nil? && inicio_em <= agora && fim_em >= agora
  def vale_para?(orgao_id) = g_orgao_ids.empty? || g_orgao_ids.include?(orgao_id.to_i)
  def orgaos = GOrgao.where(id: g_orgao_ids).na_ordem
end
