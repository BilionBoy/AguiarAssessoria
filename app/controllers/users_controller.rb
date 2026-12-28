class UsersController < ApplicationController
  before_action :somente_gestao
  before_action :set_gestao
  before_action :set_user, only: %i[edit update alternar_status]

  def index
    @q = @gestao.visiveis.ransack(params[:q])
    @pagy, @users = pagy(@q.result.order(:nome_completo), limit: 30)
  end

  def new
    @user = User.new
  end

  def create
    resultado = @gestao.criar(user_params)
    @user = resultado.registro
    return redirect_to users_path, notice: 'Usuário cadastrado. No primeiro acesso ele escolhe a própria senha.' if resultado.ok?

    render :new, status: :unprocessable_entity
  end

  def edit; end

  def update
    resultado = @gestao.atualizar(@user, user_params)
    return redirect_to users_path, notice: 'Usuário atualizado' if resultado.ok?

    render :edit, status: :unprocessable_entity
  end

  def alternar_status
    resultado = @gestao.alternar_status(@user)
    mensagem = resultado.ok? ? "#{@user.primeiro_nome}: acesso #{@user.ativo? ? "reativado" : "desativado"}" : resultado.erro
    redirect_to users_path, resultado.ok? ? { notice: mensagem } : { alert: mensagem }
  end

  private

  def set_gestao
    @gestao = Usuarios::Gestao.new(current_user)
  end

  def set_user
    @user = @gestao.visiveis.find_by(id: params[:id])
    redirect_to users_path, alert: 'Usuário não encontrado' unless @user
  end

  def user_params
    params.require(:user).permit(*Usuarios::Gestao::CAMPOS)
  end
end
