class User < ApplicationRecord
  devise :database_authenticatable, :recoverable, :rememberable, :validatable

  belongs_to :g_tipo_usuario
  belongs_to :g_status_user
  belongs_to :e_empresa, optional: true

  scope :ativos, lambda {
    joins(:g_status_user).where(g_status_users: { codigo: GStatusUser::ATIVO })
  }

  scope :da_gestao, -> { joins(:g_tipo_usuario).where(g_tipo_usuarios: { codigo: [GTipoUsuario::ADMIN, GTipoUsuario::GERENTE] }) }
  scope :inativos, lambda {
    joins(:g_status_user).where(g_status_users: { codigo: GStatusUser::INATIVO })
  }

  before_validation :normalize_cpf

  validates :nome_completo, presence: true, length: { minimum: 3 }

  validates :cpf,
            presence: true,
            uniqueness: true,
            format: { with: /\A\d{11}\z/, message: 'deve ter 11 dígitos' }

  validates :telefone,       presence: true
  validates :g_tipo_usuario, presence: true
  validates :g_status_user,  presence: true
  validates :e_empresa,      presence: true, unless: :admin?

  def admin?
    g_tipo_usuario&.codigo == GTipoUsuario::ADMIN
  end

  def gerente?
    g_tipo_usuario&.codigo == GTipoUsuario::GERENTE
  end

  # Opera a fila: responde, digita e atualiza contratos. Admin e gerente sempre operam (ADR-001 2.6).
  def operador?
    admin? || gerente? || opera?
  end

  # Valores da empresa (comissões, metas, totais pagos) e cadastros de gestão: só admin e gerente (T09).
  def gestao?
    admin? || gerente?
  end

  # Financeiro: fechamento, estornos, adiantamentos e valores da promotora (resposta 6).
  def financeiro?
    gestao? || gerencia_financeiro?
  end

  # Perfil híbrido pode ver a comissão da promotora, sem ver a de outros corretores.
  def ve_comissao_promotora_efetivo?
    financeiro? || ve_comissao_promotora?
  end

  def vendedor?
    admin? || gerente? || vende?
  end

  # Acesso desativado (ou bloqueado) não entra; o histórico da pessoa continua no sistema.
  def active_for_authentication?
    super && g_status_user&.ativo?
  end

  def inactive_message
    g_status_user&.ativo? ? super : :acesso_desativado
  end

  def ativo? = g_status_user&.ativo?

  def funcoes
    return [g_tipo_usuario&.descricao.to_s.capitalize] if gestao?

    [('Opera' if opera?), ('Vende' if vende?)].compact
  end

  def primeiro_nome
    nome_completo.to_s.split.first.to_s.capitalize
  end

  private

  def normalize_cpf
    self.cpf = cpf.to_s.gsub(/\D/, '')
  end
end
