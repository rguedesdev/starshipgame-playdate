import "CoreLibs/graphics"
import "CoreLibs/sprites"

local playdate = playdate
local gfx = playdate.graphics

gfx.setBackgroundColor(gfx.kColorBlack)

----------------------------------------------------------------------
-- GAME STATE & SCORE
----------------------------------------------------------------------
local GAME_STATE = {
    PLAYING = 1,
    GAMEOVER = 2
}
local gameState = GAME_STATE.PLAYING

-- Variáveis adicionadas para o tempo de congelamento e pontuação
local tempoColisao = 0
local score = 0

-- Lista para armazenar e atualizar os tiros ativos no jogo
local tirosAtivos = {}

----------------------------------------------------------------------
-- FUNÇÃO AUXILIAR: Redimensionamento físico (Ajuste para imagens de IA)
----------------------------------------------------------------------
local function criarImagemTamanhoCerto(imagemOriginal, largAlvo, altAlvo)
    local novaImg = gfx.image.new(largAlvo, altAlvo)
    gfx.pushContext(novaImg)
        gfx.clear(gfx.kColorClear)
        local w, h = imagemOriginal:getSize()
        imagemOriginal:drawScaled(0, 0, largAlvo / w, altAlvo / h)
    gfx.popContext()
    return novaImg
end

----------------------------------------------------------------------
-- Mecânica do Projétil (Tiro) sem Sprite Externo
----------------------------------------------------------------------
local function dispararTiro(origemX, origenY)
    local tiroSprite = gfx.sprite.new()
    
    -- Cria uma imagem vazia de 12x4 pixels e desenha um retângulo branco nela
    local tiroImg = gfx.image.new(12, 4)
    gfx.pushContext(tiroImg)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRect(0, 0, 12, 4)
    gfx.popContext()
    
    tiroSprite:setImage(tiroImg)
    tiroSprite:setSize(12, 4)
    tiroSprite:setCollideRect(0, 0, 12, 4)
    tiroSprite:setZIndex(250)
    
    -- Posiciona o tiro saindo da frente da nave (ajustado ao centro vertical)
    tiroSprite:moveTo(origemX + 40, origenY)
    tiroSprite:add()
    
    tiroSprite.velocidade = 8
    
    -- Insere o tiro criado na nossa lista de controle
    table.insert(tirosAtivos, tiroSprite)
end

----------------------------------------------------------------------
-- 1. NAVE
----------------------------------------------------------------------
local tabelaNaveOriginal = gfx.imagetable.new("assets/nave-animation")
local totalFramesNave = tabelaNaveOriginal and tabelaNaveOriginal:getLength() or 0

-- Tabela de frames encolhidos
local framesNaveProntos = {}
if tabelaNaveOriginal then
    for i = 1, totalFramesNave do
        framesNaveProntos[i] = criarImagemTamanhoCerto(tabelaNaveOriginal:getImage(i), 100, 100)
    end
end

local naveSprite = gfx.sprite.new()
naveSprite:setZIndex(300)
naveSprite:setSize(100, 100)
naveSprite:setCollideRect(10, 25, 80, 50) 
naveSprite:add()

naveSprite.frameAtual = 1
naveSprite.tempoPorFrame = 100
naveSprite.ultimoTempo = playdate.getCurrentTimeMilliseconds()
naveSprite.velocidadeTeclado = 5

function naveSprite:reset()
    self:moveTo(60, 120)
    self.frameAtual = 1
end

function naveSprite:update()
    if gameState ~= GAME_STATE.PLAYING then return end

    -- Animação
    local now = playdate.getCurrentTimeMilliseconds()
    if now - self.ultimoTempo >= self.tempoPorFrame then
        self.frameAtual = self.frameAtual + 1
        if self.frameAtual > totalFramesNave then self.frameAtual = 1 end
        self.ultimoTempo = now
    end

    local img = framesNaveProntos[self.frameAtual]
    if img then self:setImage(img) end

    ------------------------------------------------------------------
    -- INPUTS: Movimento vertical e horizontal (D-Pad + Crank)
    ------------------------------------------------------------------
    local novoX = self.x
    local novoY = self.y

    -- Movimento Vertical (Up / Down)
    if playdate.buttonIsPressed(playdate.kButtonUp) then
        novoY = novoY - self.velocidadeTeclado
    elseif playdate.buttonIsPressed(playdate.kButtonDown) then
        novoY = novoY + self.velocidadeTeclado
    end

    -- Movimento Horizontal (Left / Right)
    if playdate.buttonIsPressed(playdate.kButtonLeft) then
        novoX = novoX - self.velocidadeTeclado
    elseif playdate.buttonIsPressed(playdate.kButtonRight) then
        novoX = novoX + self.velocidadeTeclado
    end

    -- Movimento via Crank (Manivela) afeta o eixo vertical
    local mudancaCrank = playdate.getCrankChange()
    if mudancaCrank ~= 0 then
        novoY = novoY + (mudancaCrank / 2)
    end

    -- Travas de borda para o eixo Y
    if novoY < 50 then novoY = 50 end
    if novoY > 190 then novoY = 190 end

    -- Travas de borda para o eixo X (evita sair da tela nas laterais)
    if novoX < 40 then novoX = 40 end
    if novoX > 360 then novoX = 360 end

    self:moveTo(novoX, novoY)

    -- Uso do Botão B para disparar tiros enquanto joga
    if playdate.buttonJustPressed(playdate.kButtonB) then
        dispararTiro(self.x, self.y)
    end
end

----------------------------------------------------------------------
-- 2. COMETA
----------------------------------------------------------------------
local tabelaCometaOriginal = gfx.imagetable.new("assets/cometa-animation")
local totalFramesCometa = tabelaCometaOriginal and tabelaCometaOriginal:getLength() or 0

local framesCometaProntos = {}
if tabelaCometaOriginal then
    for i = 1, totalFramesCometa do
        framesCometaProntos[i] = criarImagemTamanhoCerto(tabelaCometaOriginal:getImage(i), 100, 100)
    end
end

local cometaSprite = gfx.sprite.new()
cometaSprite:setZIndex(200)
cometaSprite:setSize(100, 100)
cometaSprite:setCollideRect(10, 20, 80, 60)
cometaSprite:add()

cometaSprite.frameAtual = 1
cometaSprite.tempoPorFrame = 150
cometaSprite.ultimoTempo = playdate.getCurrentTimeMilliseconds()
cometaSprite.velocidade = 4

function cometaSprite:reset()
    self:moveTo(460, math.random(50, 190))
    self.frameAtual = 1
end

function cometaSprite:update()
    if gameState ~= GAME_STATE.PLAYING then return end

    -- Animação
    local now = playdate.getCurrentTimeMilliseconds()
    if now - self.ultimoTempo >= self.tempoPorFrame then
        self.frameAtual = self.frameAtual + 1
        if self.frameAtual > totalFramesCometa then self.frameAtual = 1 end
        self.ultimoTempo = now
    end

    local img = framesCometaProntos[self.frameAtual]
    if img then self:setImage(img) end

    -- Movimento e Reciclagem
    self:moveBy(-self.velocidade, 0)
    if self.x < -60 then
        self:moveTo(460, math.random(50, 190))
    end
end

----------------------------------------------------------------------
-- FLUXO: Reset, Colisão e Telas
----------------------------------------------------------------------
local function resetGame()
    -- Remove todos os tiros que ficaram na tela antes do reset
    for i = #tirosAtivos, 1, -1 do
        tirosAtivos[i]:remove()
        table.remove(tirosAtivos, i)
    end

    naveSprite:reset()
    cometaSprite:reset()
    gameState = GAME_STATE.PLAYING
    tempoColisao = 0
    score = 0 
end

local function checkCollision()
    if gameState ~= GAME_STATE.PLAYING then return end

    -- 1. Colisão: Nave com Cometa (Fim de Jogo)
    local hitsNave = naveSprite:overlappingSprites()
    for i = 1, #hitsNave do
        if hitsNave[i] == cometaSprite then
            gameState = GAME_STATE.GAMEOVER
            tempoColisao = playdate.getCurrentTimeMilliseconds()
            print("GAME OVER") 
            return
        end
    end

    -- 2. Colisão: Tiros com o Cometa
    for i = #tirosAtivos, 1, -1 do
        local tiro = tirosAtivos[i]
        
        -- Move o tiro para a direita
        tiro:moveBy(tiro.velocidade, 0)
        
        -- Se o tiro acertar o cometa, reseta o cometa e destrói o tiro
        local hitsTiro = tiro:overlappingSprites()
        local atingiuCometa = false
        for j = 1, #hitsTiro do
            if hitsTiro[j] == cometaSprite then
                atingiuCometa = true
                break
            end
        end
        
        if atingiuCometa then
            score = score + 10 
            cometaSprite:reset()  
            tiro:remove()         
            table.remove(tirosAtivos, i) 
        elseif tiro.x > 420 then
            -- Limpeza de memória se o tiro sair da tela sem acertar nada
            tiro:remove()
            table.remove(tirosAtivos, i)
        end
    end
end

----------------------------------------------------------------------
-- GAME LOOP
----------------------------------------------------------------------
resetGame()

function playdate.update()
    gfx.clear()

    gfx.sprite.update()
    
    if gameState == GAME_STATE.PLAYING then
        checkCollision()
        
        -- Desenha o placar em tempo real no canto superior esquerdo (X: 10, Y: 10)
        gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
        gfx.drawText("SCORE: " .. score, 10, 10)
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
        
    elseif gameState == GAME_STATE.GAMEOVER then
        local tempoAtual = playdate.getCurrentTimeMilliseconds()
        
        if tempoAtual - tempoColisao >= 500 then
            gfx.setColor(gfx.kColorBlack)
            gfx.fillRect(0, 0, 400, 240)
            
            gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
            
            -- MODIFICADO: Textos agora usam caixas de colisão de 400px (largura total) para centralizar perfeitamente
            gfx.drawTextInRect("*GAME OVER*", 0, 80, 400, 20, nil, nil, kTextAlignment.center)
            gfx.drawTextInRect("PONTOS CONQUISTADOS: " .. score, 0, 110, 400, 20, nil, nil, kTextAlignment.center)
            gfx.drawTextInRect("Pressione A para reiniciar", 0, 140, 400, 20, nil, nil, kTextAlignment.center)
            
            gfx.setImageDrawMode(gfx.kDrawModeCopy)

            -- Botão A reinicia o jogo quando em estado de Game Over
            if playdate.buttonJustPressed(playdate.kButtonA) then
                resetGame()
            end
        else
            -- Mantém o score visível no topo enquanto a tela está congelada no impacto
            gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
            gfx.drawText("SCORE: " .. score, 10, 10)
            gfx.setImageDrawMode(gfx.kDrawModeCopy)
        end
    end
end