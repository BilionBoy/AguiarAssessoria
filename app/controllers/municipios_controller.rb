# frozen_string_literal: true

# Alimenta os campos de cidade do cadastro de cliente: ?g_estado_id= lista a UF inteira; ?q= busca pelo nome
# (com ?uf= limita ao estado já escolhido).
class MunicipiosController < ApplicationController
  skip_before_action :somente_operador
  def index
    cidades = if params[:g_estado_id].present?
                Municipios::Busca.da_uf(params[:g_estado_id])
              else
                Municipios::Busca.por_nome(params[:q], sigla_uf: params[:uf])
              end
    render json: cidades
  end
end
