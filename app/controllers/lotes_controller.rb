# frozen_string_literal: true

# Lote de CPFs em três passos: colar, conferir, enviar (resposta 12).
class LotesController < ApplicationController
  def index
    @lotes = ELote.visiveis_para(current_user).includes(:g_orgao, :vendedor).recentes.limit(50)
  end

  def new
    @convenios = Lotes.convenios
  end

  def create
    r = Lotes::Montar.call(usuario: current_user, g_orgao_id: params[:g_orgao_id], texto: params[:texto], observacao: params[:observacao])
    return redirect_to(lote_path(r.registro)) if r.ok?

    @convenios = Lotes.convenios
    flash.now[:alert] = r.erro
    render :new, status: :unprocessable_entity
  end

  def show
    @lote = ELote.visiveis_para(current_user).find(params[:id])
    @itens = @lote.itens.includes(:e_solicitacao)
    @regra = Solicitacoes::CamposPorConvenio.para(@lote.g_orgao)
  end

  def enviar
    lote = ELote.visiveis_para(current_user).find(params[:id])
    r = Lotes::Enviar.call(usuario: current_user, lote: lote)
    mensagem = r.ok? ? "#{r.registro} #{r.registro == 1 ? 'pedido foi' : 'pedidos foram'} para a fila" : r.erro
    redirect_to lote_path(lote), (r.ok? ? :notice : :alert) => mensagem
  end

  private

  def acesso_de_vendedor? = true
end
