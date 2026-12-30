# frozen_string_literal: true

# Retorno programado ao cliente numa negociação; o responsável é o vendedor do pedido (resposta 8).
class ERetorno < ApplicationRecord
  STATUS = { 'pendente' => 'Pendente', 'concluido' => 'Concluído', 'cancelado' => 'Cancelado' }.freeze

  belongs_to :e_empresa
  belongs_to :e_solicitacao
  belongs_to :responsavel, class_name: 'User'
  belongs_to :criado_por, class_name: 'User'
  belongs_to :encerrado_por, class_name: 'User', optional: true

  validates :assunto, presence: true, length: { maximum: 120 }
  validates :agendado_para, presence: true
  validates :status, inclusion: { in: STATUS.keys }
  validate :agenda_no_futuro, if: -> { pendente? && will_save_change_to_agendado_para? }
  validate :sem_repetido, on: :create

  scope :pendentes, -> { where(status: 'pendente') }
  scope :na_agenda, -> { order(:agendado_para, :id) }
  scope :vencidos, -> { pendentes.where(agendado_para: ..Time.current.end_of_day) }

  # Gestão vê todos da empresa; quem vende ou opera vê só os seus.
  def self.visiveis_para(user)
    base = where(e_empresa_id: user.e_empresa_id)
    user.gestao? ? base : base.where(responsavel_id: user.id)
  end

  def pendente? = status == 'pendente'
  def status_nome = STATUS[status]
  def atrasado? = pendente? && agendado_para < Time.current
  def hoje? = agendado_para.to_date == Date.current

  def pode_mexer?(user)
    user.e_empresa_id == e_empresa_id && (user.gestao? || responsavel_id == user.id)
  end

  private

  def sem_repetido
    repetido = ERetorno.pendentes.where(e_solicitacao_id: e_solicitacao_id, agendado_para: agendado_para, assunto: assunto).exists?
    errors.add(:base, 'Esse retorno já está agendado') if repetido
  end

  def agenda_no_futuro
    errors.add(:agendado_para, 'precisa ser daqui para frente') if agendado_para && agendado_para < 5.minutes.ago
  end
end
