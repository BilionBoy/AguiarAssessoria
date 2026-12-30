class ApplicationController < ActionController::Base
  include Pagy::Backend
  include LayoutByUser
  include DevisePermittedParameters
  before_action :authenticate_user!
  before_action :exigir_troca_de_senha
  before_action :somente_operador
  rescue_from ActiveRecord::RecordNotFound, with: :registro_nao_encontrado

  private

  # Registro de outra pessoa ou que não existe: volta com aviso, sem página de erro.
  def registro_nao_encontrado
    redirect_back fallback_location: root_path, alert: 'Não encontrado ou sem acesso a este registro'
  end

  # Usuário com senha definida por outra pessoa (cadastro ou redefinição pelo
  # admin) não usa o sistema até escolher a própria senha. As telas do Devise
  # ficam liberadas para ele conseguir sair.
  def exigir_troca_de_senha
    return unless user_signed_in? && current_user.must_change_password?
    return if devise_controller?

    redirect_to edit_troca_senha_path
  end

  # Vendedor usa só a central de solicitações (e o cadastro dos próprios clientes); o resto é da operação.
  def somente_operador
    return if !user_signed_in? || devise_controller? || current_user.operador? || acesso_de_vendedor?

    alerta = controller_name == 'admin' ? nil : 'Essa área é da operação. Use a central de solicitações.'
    redirect_to e_solicitacoes_path, alert: alerta
  end

  def somente_financeiro
    redirect_to root_path, alert: 'Essa área é do financeiro.' unless current_user&.financeiro?
  end

  def somente_gestao
    redirect_to root_path, alert: 'Essa área é do administrador.' unless current_user&.gestao?
  end

  def acesso_de_vendedor?
    false
  end
end
