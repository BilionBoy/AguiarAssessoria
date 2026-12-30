# frozen_string_literal: true

# Corrige uma linha do lote e confere de novo.
class LoteItensController < ApplicationController
  def update
    lote = ELote.visiveis_para(current_user).find(params[:lote_id])
    r = Lotes::Enviar.corrigir(usuario: current_user, item: lote.itens.find(params[:id]), dados: params.permit(:nome, :identificador, :especie))
    redirect_to lote_path(lote, anchor: "linha-#{params[:id]}"), (r.ok? ? :notice : :alert) => (r.ok? ? "Linha conferida: #{r.registro.status_nome.downcase}" : r.erro)
  end

  private

  def acesso_de_vendedor? = true
end
