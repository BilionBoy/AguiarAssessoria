# frozen_string_literal: true

# Estornos, adiantamentos e créditos de ajuste por corretor (respostas 5 e 7).
class MovimentosCorretorController < ApplicationController
  before_action :somente_financeiro

  def index
    @movimentos = EMovimentoCorretor.where(e_empresa_id: current_user.e_empresa_id)
                                    .includes(:user, :e_contrato, :fechamento_itens).order(data: :desc, id: :desc)
    @movimentos = @movimentos.where(user_id: params[:corretor_id]) if params[:corretor_id].present?
  end

  def new
    @movimento = EMovimentoCorretor.new(tipo: params[:tipo].presence_in(EMovimentoCorretor::TIPOS.keys) || 'adiantamento',
                                        user_id: params[:corretor_id], e_contrato_id: params[:contrato_id], data: Date.current)
  end

  def create
    resultado = Movimentos::Lancar.call(usuario: current_user, dados: movimento_params)
    return redirect_to lancamentos_path, notice: "#{resultado.registro.tipo_nome} lançado para #{resultado.registro.user.primeiro_nome}" if resultado.ok?

    @movimento = resultado.registro || EMovimentoCorretor.new(movimento_params)
    flash.now[:alert] = resultado.erro
    render :new, status: :unprocessable_entity
  end

  def cancelar
    movimento = EMovimentoCorretor.where(e_empresa_id: current_user.e_empresa_id).find(params[:id])
    resultado = Movimentos::Lancar.cancelar(usuario: current_user, movimento: movimento)
    redirect_to lancamentos_path, (resultado.ok? ? { notice: 'Lançamento cancelado' } : { alert: resultado.erro })
  end

  private

  def acesso_de_vendedor? = current_user.financeiro?

  def movimento_params
    params.require(:e_movimento_corretor).permit(:user_id, :tipo, :e_contrato_id, :valor, :data, :observacao, :comprovante)
  end
end
