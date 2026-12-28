# frozen_string_literal: true

module Usuarios
  # Quem cuida dos acessos: admin vê todos; gerente cuida da própria empresa e nunca mexe em admin (Ajustes 01).
  class Gestao
    CAMPOS = %i[email cpf nome_completo telefone g_tipo_usuario_id e_empresa_id g_status_user_id password
                password_confirmation opera vende ve_comissao_promotora gerencia_financeiro recebe_comissao_propria].freeze

    def initialize(gestor)
      @gestor = gestor
    end

    def visiveis
      base = User.includes(:g_tipo_usuario, :g_status_user, :e_empresa)
      return base if @gestor.admin?

      base.where(e_empresa_id: @gestor.e_empresa_id).where.not(g_tipo_usuario_id: tipo_admin_id)
    end

    def tipos
      @gestor.admin? ? GTipoUsuario.order(:id) : GTipoUsuario.where.not(codigo: GTipoUsuario::ADMIN).order(:id)
    end

    def empresas
      @gestor.admin? ? EEmpresa.order(:nome_fantasia) : EEmpresa.where(id: @gestor.e_empresa_id)
    end

    def criar(dados)
      usuario = User.new
      salvar(usuario, dados, novo: true)
    end

    def atualizar(usuario, dados)
      return negar(usuario) unless pode_mexer?(usuario)

      salvar(usuario, dados, novo: false)
    end

    # Desativar no lugar de excluir: o histórico (pedidos, contratos, digitações) continua com o nome da pessoa.
    def alternar_status(usuario)
      return negar(usuario) unless pode_mexer?(usuario)
      return ServiceResult.falha('Você não pode desativar o próprio acesso', usuario) if usuario == @gestor

      codigo = usuario.g_status_user&.ativo? ? GStatusUser::INATIVO : GStatusUser::ATIVO
      usuario.update!(g_status_user: GStatusUser.find_by!(codigo: codigo))
      ServiceResult.sucesso(usuario)
    end

    def pode_mexer?(usuario)
      return true if @gestor.admin?

      !usuario.admin? && usuario.e_empresa_id == @gestor.e_empresa_id
    end

    private

    def salvar(usuario, dados, novo:)
      dados = dados.to_h.symbolize_keys.slice(*CAMPOS)
      dados = dados.except(:password, :password_confirmation) if dados[:password].blank?
      dados = travar_para_gerente(usuario, dados)
      usuario.assign_attributes(dados)
      usuario.g_tipo_usuario_id = nil if usuario.g_tipo_usuario_id.blank?
      usuario.e_empresa_id = nil if usuario.e_empresa_id.blank?
      # Senha escolhida por outra pessoa: o dono do acesso troca no primeiro login.
      usuario.must_change_password = true if novo || (usuario.encrypted_password_changed? && usuario != @gestor)
      return ServiceResult.falha(usuario.errors.full_messages.join('. '), usuario) unless usuario.save

      ServiceResult.sucesso(usuario)
    end

    def travar_para_gerente(usuario, dados)
      return dados if @gestor.admin?

      dados[:e_empresa_id] = @gestor.e_empresa_id
      dados.delete(:g_tipo_usuario_id) if dados[:g_tipo_usuario_id].to_s == tipo_admin_id.to_s
      dados.delete(:g_tipo_usuario_id) if usuario == @gestor
      dados.delete(:g_status_user_id) if usuario == @gestor
      dados
    end

    def negar(usuario)
      ServiceResult.falha('Só o administrador mexe neste acesso', usuario)
    end

    def tipo_admin_id
      @tipo_admin_id ||= GTipoUsuario.find_by(codigo: GTipoUsuario::ADMIN)&.id
    end
  end
end
