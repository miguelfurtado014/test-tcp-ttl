# Test-TcpTtl

Função PowerShell para testar uma conexão TCP com TTL definido e observar respostas ICMP dos roteadores ao longo do caminho.

**Versão 1.0 · Autoria de Emanuel Souza e Miguel Neto**

## Funcionamento

Cada chamada tenta conectar ao IP e à porta TCP informados, aplicando o TTL escolhido. Cada roteador reduz esse valor durante o encaminhamento. Quando o TTL expira, o roteador pode enviar uma resposta ICMP de tempo excedido. A função tenta associar essa resposta à sonda e mostra o IP que respondeu.

Ao repetir o teste com TTLs crescentes, é possível observar os saltos que respondem. Uma conexão estabelecida indica que a porta aceitou a conexão TCP naquele teste.

## Requisitos

- Windows com PowerShell 5.0 ou superior.
- PowerShell executado como administrador para abrir o socket de recepção ICMP.
- Endereço IPv4 de destino e acesso de rede ao ambiente investigado.

Confira a versão instalada com `$PSVersionTable.PSVersion`.

## Utilização

Baixe o projeto e abra o PowerShell na pasta do script. Carregue a função na sessão atual usando um ponto seguido de espaço antes do caminho.

```powershell
. .\Test-TcpTtl-v1.0.ps1
```

Teste um salto com o destino e a porta desejados.

```powershell
Test-TcpTtl -Ip 192.0.2.10 -Porta 4042 -Ttl 1
```

O IP `192.0.2.10` é ilustrativo. Substitua pelo endereço real do equipamento.

Para observar os próximos saltos, aumente o TTL.

```powershell
Test-TcpTtl -Ip 192.0.2.10 -Porta 4042 -Ttl 2
Test-TcpTtl -Ip 192.0.2.10 -Porta 4042 -Ttl 3
```

Para executar uma chamada por TTL de 1 a 15, inclusive após respostas de sucesso ou erro, use o laço abaixo.

```powershell
1..15 | ForEach-Object {
    Test-TcpTtl -Ip 192.0.2.10 -Porta 4042 -Ttl $_
}
```

O tempo de espera padrão é de 2 segundos. Para esperar até 5 segundos por chamada, informe `-TimeoutMs 5000`.

```powershell
Test-TcpTtl -Ip 192.0.2.10 -Porta 4042 -Ttl 3 -TimeoutMs 5000
```

O arquivo define a função. Após carregá-lo, execute os comandos na mesma sessão do PowerShell.

## Parâmetros

| Parâmetro | Finalidade | Valor esperado |
| --- | --- | --- |
| `Ip` | IPv4 de destino | Exemplo `192.0.2.10` |
| `Porta` | Porta TCP de destino | 1 a 65535 |
| `Ttl` | Limite de saltos da sonda | 1 a 255 |
| `TimeoutMs` | Prazo de espera em milissegundos | Positivo, padrão 2000 |

Informe explicitamente `Ip`, `Porta` e `Ttl`. A versão 1.0 depende das APIs de rede para parte da validação dos valores.

## Interpretação dos resultados

| Saída | Interpretação |
| --- | --- |
| `TTL expirou no roteador ...` | A função recebeu uma resposta de tempo excedido associada à porta local da sonda. |
| `porta ... ABERTA` | A conexão TCP foi estabelecida. |
| `porta ... FECHADA (recusou)` | A conclusão da conexão gerou uma exceção. Veja a limitação abaixo. |
| `inalcancavel (codigo ...)` | Houve resposta ICMP de destino inalcançável. O código indica o motivo. |
| `sem resposta` | O prazo terminou sem resultado reconhecido pela função. |

## Limitações conhecidas da versão 1.0

- Qualquer exceção de `EndConnect()` recebe o rótulo `FECHADA (recusou)`. Essa saída pode representar outros erros de rede e não confirma que o destino recebeu a sonda.
- Qualquer ICMP de destino inalcançável recebe o texto `provavel bloqueio`. Existem outros motivos para essa resposta. Os códigos 9, 10 e 13 indicam proibição administrativa.
- A verificação da conclusão TCP ocorre antes da leitura ICMP. Um erro TCP pode encerrar a chamada antes de uma resposta ICMP disponível ser examinada.
- A correlação ICMP compara a porta de origem da sonda. A validação dos cabeçalhos, IPs, protocolo e porta de destino é incompleta.
- O aviso `Sem Administrador` cobre qualquer falha na criação ou associação do socket ICMP. A causa pode ser diferente da falta de privilégio.
- Uma exceção fora dos blocos tratados pode impedir o fechamento dos sockets.
- Respostas ICMP podem ser filtradas ou limitadas. Um salto sem resposta e o último roteador visível não determinam onde há bloqueio.
- A sonda usa um novo socket e uma nova porta de origem a cada chamada. Caminhos podem variar quando há balanceamento de tráfego.

Os resultados auxiliam a investigação. A atribuição de bloqueio a um equipamento exige evidência adicional, como resposta de proibição administrativa correlacionada, logs ou captura de tráfego.

## Validação

A sintaxe foi verificada durante a preparação do projeto. A execução na rede de destino e a compatibilidade com cada versão do Windows precisam ser verificadas no ambiente de uso.

## Autoria e licença

Emanuel Souza e Miguel Neto.

A licença de distribuição ainda precisa ser definida pelos autores.
