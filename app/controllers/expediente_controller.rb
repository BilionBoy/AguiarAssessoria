# frozen_string_literal: true

# Horário do escritório e modo especial (resposta 15).
class ExpedienteController < ApplicationController
  before_action :somente_gestao

  def show
    @expediente = EExpediente.da_empresa(current_user.e_empresa_id)
    @modos = EModoEspecial.where(e_empresa_id: current_user.e_empresa_id).recentes.limit(20)
    @orgaos = GOrgao.na_ordem
  end

  def update
    r = Expediente::Configurar.salvar_normal(usuario: current_user, dados: params.permit(:hora_inicio, :hora_fim, :sabado, :domingo))
    redirect_to expediente_path, (r.ok? ? :notice : :alert) => (r.ok? ? 'Horário salvo' : r.erro)
  end

  def especial
    r = Expediente::Configurar.ativar_especial(usuario: current_user, dados: params.permit(:motivo, :inicio, :fim, :hora_inicio, :hora_fim, :sabado, :domingo, g_orgao_ids: []))
    redirect_to expediente_path, (r.ok? ? :notice : :alert) => (r.ok? ? 'Modo especial ligado' : r.erro)
  end

  def encerrar
    modo = EModoEspecial.where(e_empresa_id: current_user.e_empresa_id).find(params[:modo_id])
    r = Expediente::Configurar.encerrar_especial(usuario: current_user, modo: modo)
    redirect_to expediente_path, (r.ok? ? :notice : :alert) => (r.ok? ? 'Modo especial encerrado; voltou o horário normal' : r.erro)
  end
end
