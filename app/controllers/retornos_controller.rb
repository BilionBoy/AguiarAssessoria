# frozen_string_literal: true

# Agenda de retornos ao cliente (resposta 8): o vendedor vê os seus, a gestão vê todos.
class RetornosController < ApplicationController
  def index
    @ver = params[:ver].presence_in(%w[pendentes encerrados]) || 'pendentes'
    base = ERetorno.visiveis_para(current_user).includes(:responsavel, e_solicitacao: :e_cliente)
    base = base.where(responsavel_id: params[:responsavel_id]) if current_user.gestao? && params[:responsavel_id].present?
    @retornos = @ver == 'pendentes' ? base.pendentes.na_agenda : base.where.not(status: 'pendente').order(encerrado_em: :desc).limit(100)
    @responsaveis = User.where(id: ERetorno.visiveis_para(current_user).select(:responsavel_id)).order(:nome_completo) if current_user.gestao?
  end

  def create
    solicitacao = ESolicitacao.visiveis_para(current_user).find(params[:e_solicitacao_id])
    r = Retornos::Agendar.call(usuario: current_user, solicitacao: solicitacao, agendado_para: params[:agendado_para], assunto: params[:assunto])
    redirect_to e_solicitacao_path(solicitacao, anchor: 'acompanhamento'), (r.ok? ? :notice : :alert) => (r.ok? ? 'Retorno agendado' : r.erro)
  end

  def update
    retorno = ERetorno.visiveis_para(current_user).find(params[:id])
    r = Retornos::Atualizar.call(usuario: current_user, retorno: retorno, acao: params[:acao], agendado_para: params[:agendado_para], resultado: params[:resultado])
    destino = params[:voltar] == 'agenda' ? retornos_path : e_solicitacao_path(retorno.e_solicitacao, anchor: 'acompanhamento')
    redirect_to destino, (r.ok? ? :notice : :alert) => (r.ok? ? 'Retorno atualizado' : r.erro)
  end

  private

  def acesso_de_vendedor? = true
end
