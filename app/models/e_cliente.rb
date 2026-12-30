# frozen_string_literal: true

class ECliente < ApplicationRecord
  include ValidacoesPorOrgao
  include ValorMonetario
  include DataPlausivel

  # Associações
  belongs_to :e_empresa,        optional: true
  belongs_to :g_status_cliente, optional: true
  belongs_to :g_sexo,           optional: true
  belongs_to :g_estado,         optional: true
  belongs_to :g_cidade,         optional: true
  belongs_to :g_bairro,         optional: true
  belongs_to :g_tipo_beneficio, optional: true
  belongs_to :g_margem_tipo,    optional: true
  belongs_to :g_banco,          optional: true
  belongs_to :endereco_g_cidade, class_name: 'GCidade', optional: true

  has_and_belongs_to_many :g_orgaos, join_table: :e_clientes_g_orgaos

  has_one_attached  :comprovante_residencia
  has_one_attached  :foto_contracheque
  has_one_attached  :documento_identificacao
  has_many_attached :outros_documentos
  include AnexoSeguro
  anexo_seguro :comprovante_residencia, :foto_contracheque, :documento_identificacao, :outros_documentos

  valor_monetario :ultima_margem

  scope :em_ordem_alfabetica, -> { order(:nome_completo, :id) }

  before_validation :set_status_padrao, on: :create
  before_validation :normalizar_documentos

  # Validações
  data_plausivel :data_nascimento, ate_hoje: true
  data_plausivel :data_ultima_margem, :data_admissao
  validates :nome_completo,   presence: true
  validates :cpf,             presence: true, uniqueness: true
  validate :cpf_valido, if: :will_save_change_to_cpf?
  validate :cpf_representante_valido, if: :cpf_representante_alterado?

  def cpf_formatado
    DocumentoPessoal.cpf_formatado(cpf)
  end

  def bairro_exibicao
    bairro.presence || g_bairro&.descricao
  end

  def endereco_completo
    linha = [endereco.presence, numero.presence].compact.join(', ')
    cidade = endereco_g_cidade && "#{endereco_g_cidade.nome_fantasia}/#{endereco_g_cidade.g_estado&.sigla}"
    [linha.presence, bairro_exibicao, complemento.presence, cidade, cep.presence && "CEP #{cep}"].compact.join(' - ')
  end

  private

  def set_status_padrao
    return if g_status_cliente_id.present?

    status_ativo = GStatusCliente.find_by('lower(descricao) = ?', 'ativo')
    self.g_status_cliente = status_ativo if status_ativo
  end

  def normalizar_documentos
    self.cpf = DocumentoPessoal.digitos(cpf).presence if cpf.present?
    self.cpf_representante_legal = DocumentoPessoal.digitos(cpf_representante_legal).presence
    self.telefone = DocumentoPessoal.telefone_formatado(telefone)
    self.cep = DocumentoPessoal.cep_formatado(cep)
  end

  def cpf_valido
    errors.add(:cpf, 'inválido (confira os 11 números)') if cpf.present? && !DocumentoPessoal.cpf_valido?(cpf)
  end

  def cpf_representante_alterado?
    cpf_representante_legal.present? && will_save_change_to_cpf_representante_legal?
  end

  def cpf_representante_valido
    errors.add(:cpf_representante_legal, 'inválido') unless DocumentoPessoal.cpf_valido?(cpf_representante_legal)
  end
end
