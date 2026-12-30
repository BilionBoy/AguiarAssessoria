# frozen_string_literal: true

module Metas
  # Grava as metas do mês de uma vez: em branco tira a meta, "empresa" é a meta geral.
  module Definir
    module_function

    def call(usuario:, mes:, valores:)
      return ServiceResult.falha('Só a gestão define metas') unless usuario.gestao?

      mes = mes.beginning_of_month
      ids = User.where(e_empresa_id: usuario.e_empresa_id).pluck(:id)
      EMeta.transaction do
        valores.to_h.each do |chave, texto|
          user_id = chave.to_s == 'empresa' ? nil : chave.to_i
          next if user_id && !ids.include?(user_id)

          gravar(usuario, mes, user_id, ValorMonetario.parse(texto))
        end
      end
      ServiceResult.sucesso(mes)
    rescue ArgumentError => e
      ServiceResult.falha(e.message)
    end

    def gravar(usuario, mes, user_id, valor)
      metas = EMeta.where(e_empresa_id: usuario.e_empresa_id, user_id: user_id, referencia: mes..mes.end_of_month)
      return metas.destroy_all if valor.nil? || valor.to_d.zero?

      meta = metas.first || EMeta.new(e_empresa_id: usuario.e_empresa_id, user_id: user_id, referencia: mes, created_by: usuario.email)
      meta.update!(valor_meta: valor, updated_by: usuario.email, descricao: user_id ? 'Meta individual' : 'Meta da empresa')
      metas.where.not(id: meta.id).destroy_all
    end
  end
end
