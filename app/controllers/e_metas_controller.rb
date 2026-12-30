# frozen_string_literal: true

# Metas do mês por corretor e da empresa, contra o valor liberado pago ao cliente (resposta 11).
class EMetasController < ApplicationController
  before_action :somente_gestao

  def index
    @mes = mes_escolhido
    @painel = Metas::Painel.call(empresa_id: current_user.e_empresa_id, mes: @mes)
  end

  def definir
    mes = mes_escolhido
    r = Metas::Definir.call(usuario: current_user, mes: mes, valores: params.fetch(:metas, {}).permit!.to_h)
    redirect_to e_metas_path(mes: mes.strftime('%Y-%m')), (r.ok? ? :notice : :alert) => (r.ok? ? 'Metas do mês salvas' : r.erro)
  end

  private

  def mes_escolhido
    Date.strptime(params[:mes].to_s, '%Y-%m')
  rescue ArgumentError
    Date.current.beginning_of_month
  end
end
