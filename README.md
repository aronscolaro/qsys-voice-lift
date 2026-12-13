# Voice Lift by Zone

Developed by Aron Scolaro - aronscolaro.com

Um único plugin para o Q-SYS Designer reúne a matriz de reforço por zona e o editor de cobertura do Shure MXA925. Cada instância oferece de **1 a 16 entradas mono** e de **2 a 8 zonas de caixas**. Microfones boundary e MXA925 podem compartilhar a matriz.

## Download

[Baixar o plugin v1.2.0.0 para Q-SYS Designer](https://github.com/aronscolaro/qsys-voice-lift/raw/refs/heads/main/Voice%20Lift%20by%20Zone.qplug)

Para experimentar a planta com dados simulados, baixe o HTML e abra-o no navegador. Arraste a mesa ou alterne entre os presets **Boardroom** e **Presentation** para ver quais caixas recebem cada microfone. [Baixar a prévia interativa](https://github.com/aronscolaro/qsys-voice-lift/raw/refs/heads/main/docs/room-planner.html)

![Planta simulada com a mesa, os microfones, as caixas e a matriz de envios](docs/room-planner.png)

## Planta da sala e presets de mesa

1. Em **Room planner**, clique em **Start room editor**. Copie o endereço completo do campo ao lado e abra-o no navegador de um computador na rede de controle. O próprio plugin serve o editor. A porta inicial é 54825. Para usar mais de uma instância no mesmo Core, configure uma porta diferente em cada uma. **Stop room editor** encerra a sessão. [Servidor TCP do Q-SYS](https://help.qsys.com/Content/Control_Scripting/Using_Lua_in_Q-Sys/TcpSocketServer.htm)
2. Em **Room dimensions**, informe a largura e a profundidade em metros. Arraste a mesa, os microfones e as caixas na planta. O **Inspector** também permite digitar coordenadas, ajustar o tamanho da mesa e girá-la em passos de 90°. As setas movem o objeto selecionado em 10 cm e **Shift** com uma seta move 50 cm.
3. Use **+ Microphone** para atribuir uma entrada disponível. Em um boundary sobre a mesa, marque **Attach to table** para que ele acompanhe a translação e a rotação dela. Uma entrada direta de lóbulo representa o centro da captação desse lóbulo. Em **MXA925 / Automix**, posicione o array no teto e informe o **Control IP** do MXA físico. **+ Speaker** adiciona uma caixa e **Output zone** associa a caixa à sua saída. Várias caixas podem compartilhar uma saída.
4. A **Routing preview** muda durante o arraste. O plugin bloqueia os grupos das caixas mais próximas de cada captação, incluindo empates, e de todas as caixas dentro do **Exclusion radius**. Em **Additional pickup zones** você pode bloquear outras zonas. Uma zona sem caixas na planta fica sem envio. O Automix só alimenta destinos com **Receive Automix** habilitado. **Apply layout** grava esse mapa na matriz e coloca o reforço em mudo. Os ajustes de ganho existentes são preservados.
5. Para salvar uma posição da mesa, use **Save preset**, escolha um dos oito slots, dê um nome e clique em **Save and apply**. Depois de alterar a posição, grave outro slot. **Recall** restaura as dimensões da sala, a mesa, os microfones, seus vínculos e as posições e zonas das caixas. O plugin recalcula os envios usando o cadastro atual de equipamentos. Os IPs e ganhos continuam compartilhados entre presets. No painel nativo, **Recall preset** faz a mesma operação e **Save applied layout** salva a última planta aplicada. Os controles **RoomSlot** e **RoomRecall** podem ser expostos para uma UCI. Na prévia offline, os presets ficam no navegador.
6. Para associar a área automática de um MXA à mesa, marque **Use table footprint** e indique o número da área e a rotação do array em relação aos eixos da planta. Use **Additional pickup zones** para registrar outras áreas ativas desse Automix. Após aplicar ou recuperar a planta, selecione o mesmo MXA e a área dinâmica na aba **MXA925**. Clique em **Read microphone**, depois em **Use table bounds** e **Apply rectangle**. A entrada só fica elegível para reforço quando o microfone confirma a área esperada e sua inclusão no Automix. Para incluir uma área silenciada, use **Include in Automix**.

## Instalar e ligar o áudio

Se estiver atualizando a versão 1.0, substitua `Voice Lift por Zonas.qplug` por `Voice Lift by Zone.qplug` na pasta de plugins.

1. Copie `Voice Lift by Zone.qplug` para `Documentos\QSC\Q-Sys Designer\Plugins` no computador Windows e abra novamente o Q-SYS Designer. Em **Schematic Elements → Plugins → Audio**, arraste **Voice Lift by Zone** para o esquema. [Instalação de plugins Q-SYS](https://help.qsys.com/DeveloperHelp/Content/Getting_Started/Building_a_Plugin.htm)
2. Nas propriedades do bloco, defina **Inputs** e **Zones**. Ligue cada sinal de captação a um pino **Mic**. Ligue cada pino **Zone** à cadeia de saída do respectivo grupo de caixas. A matriz de áudio está dentro do plugin. [Matriz nativa do Q-SYS](https://help.qsys.com/Content/Schematic_Library/mixer.htm)
3. Abra o painel em emulação (**F6**) ou no Core. Em **Zones**, dê nomes às saídas, por exemplo *Frente*, *Fundo* e *Foyer*. Em **Sources**, selecione o perfil de cada entrada e marque as zonas nas quais ela capta fala. Uma entrada com o mapa vazio fica silenciada.

| Perfil em Sources | Sinal que entra no pino Mic | Configuração |
| --- | --- | --- |
| Boundary | Canal individual do microfone de superfície, após o pré-amplificador ou a interface | Marque a posição de captação. Ajuste o ganho do pré e a alimentação conforme o modelo. Se usar um automixer externo, mantenha as saídas individuais no caminho do voice lift. |
| MXA925 / L1 a L8 | Saída Dante direta do lóbulo correspondente | Atribua o MXA físico e marque a zona do **lóbulo**. O modo de lóbulos usa **Automatic Coverage Off**. |
| MXA925 / Automix | Uma saída Dante Automix do microfone | Atribua o MXA físico e marque **todas** as zonas cobertas pelas áreas ativas. Em **Zones**, habilite **Receive Automix** nas saídas que devem receber esse sinal. As zonas de captação continuam bloqueadas. |

O MXA925 fornece até oito saídas diretas no modo de lóbulos. Para voice lift multizona com roteamento independente da fala de cada zona, a Shure especifica esse modo. Com cobertura automática ligada, até oito áreas contribuem para o mesmo Automix. As assinaturas Dante são feitas no projeto de áudio, e o IP digitado no plugin serve para controlar o microfone. [Guia do MXA925, cobertura e saídas](https://pubs.shure.com/view/guide/MXA925/en-US.pdf#page=15)

## Informar os IPs dos MXA925

Ao escolher um perfil MXA925 em **Sources**, aparece o seletor do dispositivo e o campo **Control IP for MXA** seguido do número do dispositivo. Use um cadastro por microfone físico. Por exemplo, três lóbulos de um mesmo array devem apontar para **MXA 1** e compartilham o endereço. Se houver um segundo array, atribua suas entradas a **MXA 2** e informe o segundo IP. Em um projeto só com boundaries, os campos de IP ficam ocultos.

Na aba **MXA925**, selecione o equipamento e clique em **Read microphone**. O plugin consulta o modelo e o modo no endereço informado, pela porta TCP 2202. Se o modo atual diferir do perfil escolhido, o painel oferece **Enable automatic coverage** ou **Enable lobe mode**. Essa ação altera o modo do microfone inteiro e pode afetar as saídas Dante usadas em uma conferência. Consulte e configure cada MXA pelo seletor. [Protocolo de controle do MXA925](https://www.shure.com/en-US/docs/commandstrings/MXA925)

## Limitar a cobertura automática

1. Escolha **MXA925 / Automix** na entrada e abra a aba **MXA925**. Clique em **Read microphone**. Ative a cobertura automática se o painel indicar modo de lóbulos.
2. Escolha o índice em **Area 1–8**. O equipamento sai de fábrica com uma área dinâmica. Use um índice dinâmico já existente para redimensioná-lo. Áreas adicionais podem ser criadas no Shure Designer, em **Coverage → Add coverage**. Uma área dedicada pode ser consultada, incluída ou silenciada pelo plugin. [Áreas de cobertura do MXA925](https://pubs.shure.com/view/guide/MXA925/en-US.pdf#page=17)
3. Digite os limites **X minimum**, **Y maximum**, **X maximum** e **Y minimum**, em metros, relativos ao centro e aos eixos do microfone instalado. Por exemplo, **X de −2 a +2 m** e **Y de −1 a +2 m** desenham uma área de **4 × 3 m**. O traço amarelo mostra o rascunho e o verde mostra a última leitura do equipamento. Clique em **Apply rectangle**. O painel só confirma quando relê os quatro limites no MXA. A largura e a profundidade permitidas vão de 1,83 a 15,24 m, o centro fica a até 7,62 m do microfone, e as áreas devem respeitar as regras de sobreposição do fabricante. Confira a orientação do array antes de transferir medidas de uma planta. [Coordenadas e limites dos comandos Shure](https://www.shure.com/en-US/docs/commandstrings/MXA925)
4. Para usar exclusivamente esse retângulo no Automix, escolha cada outra área existente e clique em **Mute area**. Confira **included in Automix** na área desejada. Esse ajuste afeta também quem recebe o Automix em uma chamada.
5. Para atenuar sons de fora das áreas, ajuste **Virtual Acoustic Boundary** entre **0** (desligado) e **20** e clique em **Apply strength**. A intensidade vale para o microfone inteiro. Faça uma prova com alguém falando dentro da área e outra pessoa falando fora. A rejeição obtida depende da acústica e do posicionamento. [Virtual Acoustic Boundary no MXA925](https://pubs.shure.com/view/guide/MXA925/en-US.pdf#page=42)

## Ajustar o voice lift

Em **Sends**, cada linha é uma entrada e cada coluna é uma saída. A célula **Pickup zone** indica um retorno bloqueado. **Send** permite o envio com o ganho indicado e **Muted** interrompe essa rota. **Output zone** permite ouvir uma zona por vez durante o ajuste. Na configuração inicial, os envios elegíveis começam em **−24 dB digitais** e o reforço geral começa em mudo. Esse valor é um ponto de partida do plugin. O ganho de operação depende dos microfones, das caixas e da sala.

Por exemplo, para um boundary na frente e outro no fundo, marque **Z1** na entrada do primeiro e **Z2** na do segundo. O participante da frente pode ser ouvido nas caixas do fundo e vice-versa. Para uma mesa coberta por um MXA em modo automático, marque todas as zonas que intersectam a mesa. Se quiser alimentar o foyer com esse Automix, habilite **Receive Automix** na saída do foyer. [Aplicação de voice lift por zonas](https://help.shure.com/en-US/insights/voice-lift-takes-communication-to-a-new-level)

Confira os pinos com os amplificadores em nível baixo. Selecione uma saída e clique em **Enable voice lift**. Fale em cada posição, ouça o ganho e a margem antes da realimentação e ajuste somente os envios necessários. Ao terminar, selecione **All zones**. O botão geral e o estado podem ser expostos como pinos de controle.

O plugin volta ao mudo geral ao iniciar, ao mudar o mapa de captação, o perfil ou o cadastro de IP, e ao enviar uma alteração ao MXA. Depois de editar uma área, revise quais zonas ela cobre antes de religar o reforço. O mapa de caixas é associado pelo instalador. O painel consulta um MXA de cada vez. Para conferir alterações feitas por outro sistema, use **Read microphone** no dispositivo correspondente.

## Validação

Execute `lua tests/simulate.lua` nesta pasta com Lua 5.3 e o módulo `dkjson` ou `rapidjson`. Os testes cobrem pinos, páginas, mix-minus, registro de IP, transações com o MXA, requisições HTTP fragmentadas, matriz calculada pela planta, troca e recuperação de presets, restauração com outra quantidade de entradas e a confirmação da área da mesa. A renderização no Q-SYS Designer e a passagem de áudio no Core com microfones físicos ainda precisam de validação. [Modos de operação do Q-SYS](https://help.qsys.com/Content/Q-Sys_Designer/003_Emulate_Mode.htm)
