# frozen_string_literal: true

# CPF gravado só com números (o índice único não deixa o mesmo CPF entrar com e sem máscara);
# telefone e CEP gravados já no formato de exibição.
module DocumentoPessoal
  module_function

  def digitos(valor)
    valor.to_s.gsub(/\D/, '')
  end

  def cpf_formatado(valor)
    d = digitos(valor)
    d.size == 11 ? "#{d[0, 3]}.#{d[3, 3]}.#{d[6, 3]}-#{d[9, 2]}" : valor.to_s
  end

  def cpf_valido?(valor)
    d = digitos(valor).chars.map(&:to_i)
    return false if d.size != 11 || d.uniq.size == 1

    [9, 10].all? do |n|
      soma = d.first(n).each_with_index.sum { |x, i| x * (n + 1 - i) }
      ((soma * 10) % 11) % 10 == d[n]
    end
  end

  def telefone_formatado(valor)
    d = digitos(valor)
    case d.size
    when 11 then "(#{d[0, 2]}) #{d[2, 5]}-#{d[7, 4]}"
    when 10 then "(#{d[0, 2]}) #{d[2, 4]}-#{d[6, 4]}"
    else valor.to_s.strip.presence
    end
  end

  def cep_formatado(valor)
    d = digitos(valor)
    d.size == 8 ? "#{d[0, 5]}-#{d[5, 3]}" : valor.to_s.strip.presence
  end
end
