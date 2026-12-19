# frozen_string_literal: true

# Correções: o operador pede, o vendedor responde no mesmo pedido (Dossiê OP-07).
class EPendenciasController < ApplicationController
  rescue_from ActiveRecord::RecordNotFound, with: -> { redirect_to e_solicitacoes_path, alert: 'Pedido não encontrado' }
  def create
    solicitacao = ESolicitacao.visiveis_para(current_user).find(params[:e_solicitacao_id])
    dados = params.require(:pendencia).permit(:motivo, :detalhe, :e_operacao_id, :e_contrato_id).to_h.symbolize_keys
    resultado = Pendencias::Abrir.call(solicitacao: solicitacao, usuario: current_user, **dados)
    voltar(solicitacao, resultado, 'Correção pedida ao vendedor')
  end

  def responder
    pendencia = EPendencia.joins(:e_solicitacao).merge(ESolicitacao.visiveis_para(current_user)).find(params[:id])
    dados = params.require(:correcao).permit(:retorno, anexos: [])
    resultado = Pendencias::Responder.call(pendencia: pendencia, usuario: current_user, retorno: dados[:retorno],
                                           anexos: dados[:anexos]&.compact_blank)
    voltar(pendencia.e_solicitacao, resultado, 'Correção enviada. O pedido voltou para o operador.')
  end

  private

  def acesso_de_vendedor?
    action_name == 'responder'
  end

  def voltar(solicitacao, resultado, mensagem)
    if resultado.ok?
      redirect_to e_solicitacao_path(solicitacao), notice: mensagem
    else
      redirect_to e_solicitacao_path(solicitacao), alert: resultado.erro
    end
  end
end
