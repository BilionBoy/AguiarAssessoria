# frozen_string_literal: true

# Promotoras que pagam a comissão; não se exclui, só desativa (resposta 4).
class GPromotorasController < ApplicationController
  before_action :somente_financeiro
  before_action :set_promotora, only: %i[edit update]

  def index
    @promotoras = GPromotora.na_ordem
  end

  def new
    @promotora = GPromotora.new
  end

  def edit; end

  def create
    @promotora = GPromotora.new(promotora_params)
    return redirect_to g_promotoras_path, notice: "#{@promotora.nome}: cadastrada" if @promotora.save

    render :new, status: :unprocessable_entity
  end

  def update
    return redirect_to g_promotoras_path, notice: "#{@promotora.nome}: atualizada", status: :see_other if @promotora.update(promotora_params)

    render :edit, status: :unprocessable_entity
  end

  private

  def acesso_de_vendedor? = current_user.financeiro?

  def set_promotora
    @promotora = GPromotora.find(params[:id])
  end

  def promotora_params
    params.require(:g_promotora).permit(:nome, :ativa)
  end
end
