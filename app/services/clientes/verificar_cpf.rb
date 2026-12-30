# frozen_string_literal: true

module Clientes
  # Confere o CPF no botão Próximo do cadastro: dígito e se já existe (FOR-09).
  class VerificarCpf
    def self.call(cpf:, ignorar_id: nil)
      numeros = cpf.to_s.gsub(/\D/, '')
      return ServiceResult.falha('Informe o CPF') if numeros.blank?
      return ServiceResult.falha('CPF inválido: confira os 11 números') unless DocumentoPessoal.cpf_valido?(numeros)

      outro = ECliente.where(cpf: numeros).where.not(id: ignorar_id.presence).exists?
      return ServiceResult.falha('Este CPF já está cadastrado: busque o cliente na lista de clientes') if outro

      ServiceResult.sucesso
    end
  end
end
