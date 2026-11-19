# frozen_string_literal: true

# Alimenta os campos de cidade do cadastro de cliente: ?g_estado_id= lista a UF inteira; ?q= busca pelo nome.
class MunicipiosController < ApplicationController
  def index
    cidades = if params[:g_estado_id].present?
                Municipios::Busca.da_uf(params[:g_estado_id])
              else
                Municipios::Busca.por_nome(params[:q])
              end
    render json: cidades
  end
end
