# Ritmo

[English](README.md) · **Português**

Um app de Mac para acompanhar os estudos para concursos, com timer Pomodoro.

O Ritmo transforma a pasta do seu curso em um checklist do edital e cronometra o estudo em relação a uma meta diária. Ele mostra quanto do edital você já cobriu, o que o ciclo de estudos manda estudar hoje e quantas horas você já estudou.

## Recursos

- **Progresso no edital.** Importe a pasta do curso, com uma subpasta por matéria e PDFs numerados dentro. Cada PDF vira uma aula, e o Ritmo lê os tópicos dos marcadores ou do sumário do PDF. Marque aulas e tópicos conforme avança, no geral e por matéria.
- **Timer Pomodoro.** Blocos de foco de 40 minutos, com descansos de 5 minutos e um descanso longo de 15 minutos por padrão, ligados à matéria e à aula. Só o tempo de foco conta nas suas horas.
- **Timer na barra de menus.** O tempo restante, com segundos, e um menu para iniciar, pausar, continuar, parar e registrar, ou pular o descanso.
- **Notificações** com o som do sistema ao fim de cada foco e de cada descanso.
- **Meta diária** em horas e minutos. Cada dia mantém a meta que tinha, então aumentar a meta depois não muda o passado.
- **Ciclo de estudos.** Um ciclo de sete dias (D1–D7) que mostra o que estudar hoje e a próxima aula não concluída de cada matéria.
- **Grade de dias de estudo.** Uma grade no estilo do GitHub na tela Hoje, com cada dia colorido conforme a parte da meta daquele dia que você cumpriu.
- **Histórico.** Tempo por dia em relação à meta, tempo por matéria, total geral, sequência de dias e todas as sessões. Dá para adicionar tempo à mão quando você estudou longe do computador.
- **Vários concursos.** As matérias são suas, não de uma prova, então o progresso numa matéria continua valendo no próximo concurso que a usar.
- **Inglês e português do Brasil**, escolhidos nos Ajustes.

## Instalação

1. Baixe o `Ritmo-<versão>.dmg` mais recente em [Releases](https://github.com/eloymelo/ritmo/releases/latest).
2. Abra o DMG e arraste o Ritmo para Aplicativos.
3. Abra o Ritmo. O macOS bloqueia na primeira vez, porque o app não é notarizado pela Apple (isso exige uma conta de desenvolvedor paga). Vá em Ajustes do Sistema › Privacidade e Segurança e clique em **Abrir Mesmo Assim**. Isso só é preciso uma vez.
4. Permita as notificações quando o Ritmo pedir.

Requer macOS 14 ou mais recente, em Mac com Apple silicon ou Intel.

## Primeiro uso

Na primeira vez que abre, o Ritmo pede três coisas:

1. **Pasta de dados:** onde seus dados ficam. Por padrão, é a pasta própria do Ritmo em `~/Library/Application Support/Ritmo`. Para usar o Ritmo em mais de um Mac, escolha uma pasta no iCloud Drive. Escolha uma pasta que já tenha dados do Ritmo para abri-la como está.
2. **Meta diária** em horas e minutos.
3. **Primeiro concurso:** o nome e, se quiser, a pasta do curso para importar.

Depois abra a aba Edital e clique em **Encontrar tópicos nos PDFs**. Tudo o que foi definido na configuração pode ser mudado depois nos Ajustes.

## Estrutura da pasta do curso

```
Meu curso/
  Portugues/
    1. Ortografia Oficial.pdf
    2. Emprego das classes de palavras.pdf
  Conhecimentos Bancarios/
    1. Estrutura do Sistema Financeiro Nacional.pdf
    ...
```

O número antes do título define a ordem das aulas. Nomes de pasta sem acento recebem os acentos de volta nas palavras comuns (Portugues → Português, Matematica → Matemática), e todo nome pode ser editado durante a importação. Os PDFs ficam onde estão; o Ritmo só aponta para eles.

## Seus dados

Tudo fica no seu computador, como arquivos JSON simples, por padrão em `~/Library/Application Support/Ritmo`, que o Time Machine inclui no backup. Você pode escolher outra pasta, por exemplo uma no iCloud Drive para compartilhar os dados entre Macs; Ajustes › **Mostrar no Finder** abre a pasta. Não há conta, servidor nem rastreamento. Os arquivos estão documentados em [docs/data-format.md](docs/data-format.md) (em inglês), então você pode fazer backup, ler ou mover.

## Compilar a partir do código

Você precisa do Xcode e do [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`):

```bash
git clone https://github.com/eloymelo/ritmo.git
cd ritmo/macos
./install.sh
```

O script compila uma versão release e a instala em `/Applications`. Detalhes sobre compilação, releases e traduções estão em [macos/README.md](macos/README.md) (em inglês).

## Versão web

A pasta `web/` guarda a primeira versão, um piloto de página única que roda como app instalado pelo app Claude para desktop. Ela lê e grava a mesma pasta de dados. Fica no repositório como referência e não é mais desenvolvida.

## Repositório

| Caminho | O que é |
|---|---|
| `macos/` | O app de Mac (SwiftUI e AppKit) |
| `web/` | O piloto web |
| `docs/data-format.md` | Os arquivos da pasta de dados |
| `CHANGELOG.md` | Mudanças por versão |

O código está no [GitHub](https://github.com/eloymelo/ritmo), com um espelho no [Codeberg](https://codeberg.org/eloymelo/ritmo). As releases com o DMG ficam no GitHub.

## Licença

[MIT](LICENSE).
