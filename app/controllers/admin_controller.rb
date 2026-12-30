class AdminController < ApplicationController
  def index
    # Total de clientes
    @clientes = current_user.e_empresa.e_clientes.count

    @painel = Solicitacoes::Painel.call(current_user)

    # Produção = contratos pagos; proposta em andamento fica à parte (Dossiê OP-10)
    @total_contratos = current_user.e_empresa.e_contratos.pagos.count
    @valor_total_contratos = current_user.e_empresa.e_contratos.pagos.sum(:valor_total)

    # Contratos do mês atual
    mes_atual = Date.current.beginning_of_month..Date.current.end_of_month

    @contratos_pendentes = @painel[:contratos_andamento]

    # Comissão recebida da promotora no mês e meta pelo valor liberado pago (respostas 4 e 11)
    @comissoes_mes = Metas::Realizado.comissao_recebida(empresa_id: current_user.e_empresa_id)
    @meta_mes = current_user.e_empresa.e_metas.where(referencia: mes_atual).sum(:valor_meta)
    @realizado_mes = Metas::Realizado.call(empresa_id: current_user.e_empresa_id)

    # Percentual de metas alcançadas
    @percentual_metas = @meta_mes > 0 ? ((@realizado_mes / @meta_mes) * 100).round(1) : 0

    # Contratos recentes (últimos 10)
    @contratos_recentes = current_user.e_empresa.e_contratos
                                      .includes(:e_cliente, :g_status_contrato, :user)
                                      .order(data_cadastro: :desc)
                                      .limit(10)

    # Crescimento da comissão recebida em relação ao mês anterior
    anterior = Metas::Realizado.comissao_recebida(empresa_id: current_user.e_empresa_id, mes: Date.current - 1.month)
    @crescimento_comissoes = anterior.positive? ? (((@comissoes_mes - anterior) / anterior) * 100).round(1) : 0
  end

  def new
  end
end
