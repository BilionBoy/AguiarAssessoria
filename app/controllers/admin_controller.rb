class AdminController < ApplicationController
  def index
    @painel = Solicitacoes::Painel.call(current_user)

    # Resumo do mês para a gestão: valor pago ao cliente, meta e comissão recebida (respostas 4 e 11)
    if current_user.gestao?
      empresa_mes = Metas::Painel.call(empresa_id: current_user.e_empresa_id)[:empresa]
      @meta_mes = empresa_mes[:meta].to_d
      @realizado_mes = empresa_mes[:realizado]
      @contratos_mes = empresa_mes[:contratos]
      @percentual_metas = empresa_mes[:percentual].to_d
      @comissoes_mes = Metas::Realizado.comissao_recebida(empresa_id: current_user.e_empresa_id)
    end

    @contratos_recentes = current_user.e_empresa.e_contratos
                                      .includes(:e_cliente, :g_status_contrato, :user)
                                      .order(data_cadastro: :desc)
                                      .limit(10)
  end

  def new
  end
end
