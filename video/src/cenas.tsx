import type React from "react";
import {
  AbsoluteFill,
  Easing,
  interpolate,
  Series,
  useCurrentFrame,
  useVideoConfig,
} from "remotion";
import { COR, FONTE, Fala, marca, Selo, Sprite, Surge, Trecho, Veu } from "./base";

const centro: React.CSSProperties = {
  justifyContent: "center",
  alignItems: "center",
  fontFamily: FONTE,
  color: COR.texto,
};

const kicker: React.CSSProperties = {
  color: COR.ambarClaro,
  fontSize: 40,
  fontWeight: 700,
  letterSpacing: 10,
  textTransform: "uppercase",
};

// ---------------------------------------------------------------- 1. abertura
export const Abertura: React.FC = () => (
  <AbsoluteFill>
    <Trecho
      de={marca("f3_arvores") + 5}
      ate={marca("f3_arvores") + 14}
      volume={0}
      zoom={[1.2, 1.32]}
      filtro="blur(9px) brightness(0.8) saturate(1.1)"
    />
    <Veu opacidade={0.55} />
    <AbsoluteFill style={{ ...centro, flexDirection: "column", gap: 34, padding: "0 140px" }}>
      <Surge atraso={0.2}>
        <div style={kicker}>Cerrado</div>
      </Surge>
      <Surge atraso={0.6}>
        <div style={{ fontSize: 92, fontWeight: 700, textAlign: "center", lineHeight: 1.1, textWrap: "balance" }}>
          A savana mais rica em vida do planeta
        </div>
      </Surge>
      <Surge atraso={3.95}>
        <div style={{ fontSize: 58, textAlign: "center", color: COR.textoFraco }}>
          e um dos biomas mais <span style={{ color: COR.ambarClaro, fontWeight: 700 }}>ameaçados</span> do Brasil
        </div>
      </Surge>
    </AbsoluteFill>
    <Fala id="abertura" legenda={false} />
  </AbsoluteFill>
);

// ---------------------------------------------------------------- 2. ideia
const Chip: React.FC<{ children: React.ReactNode; destaque?: boolean }> = ({ children, destaque }) => (
  <div
    style={{
      padding: "14px 26px",
      borderRadius: 999,
      fontSize: 38,
      fontWeight: 700,
      backgroundColor: destaque ? COR.ambar : COR.painelClaro,
      color: destaque ? COR.fundo : COR.texto,
      border: `3px solid ${destaque ? COR.ambarClaro : COR.borda}`,
    }}
  >
    {children}
  </div>
);

export const Ideia: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  return (
    <AbsoluteFill style={{ backgroundColor: COR.fundo }}>
      <Trecho de={marca("f1_construir")} ate={marca("f1_construir") + 14} volume={0} zoom={[1.1, 1.15]} filtro="blur(14px) brightness(0.45)" />
      <AbsoluteFill style={{ flexDirection: "row", alignItems: "center", padding: "0 100px", gap: 70, fontFamily: FONTE, color: COR.texto }}>
        <div style={{ width: 640, display: "flex", flexDirection: "column", gap: 26 }}>
          <Surge atraso={1.0}>
            <div style={kicker}>A ideia</div>
          </Surge>
          <Surge atraso={1.3}>
            <div style={{ fontSize: 96, fontWeight: 700, lineHeight: 1.02 }}>Refúgio do Cerrado</div>
          </Surge>
          <Surge atraso={2.4}>
            <div style={{ fontSize: 46, color: COR.textoFraco, lineHeight: 1.25 }}>
              Um jogo de gestão sobre <b style={{ color: COR.texto }}>acolher</b>, não capturar.
            </div>
          </Surge>
          <div style={{ display: "flex", flexWrap: "wrap", gap: 16, marginTop: 14 }}>
            <Surge atraso={5.0}><Chip>Sem compra</Chip></Surge>
            <Surge atraso={5.6}><Chip>Sem captura</Chip></Surge>
            <Surge atraso={8.3}><Chip destaque>Animais resgatados</Chip></Surge>
          </div>
        </div>
        <div
          style={{
            width: 1040,
            height: 585,
            borderRadius: 22,
            overflow: "hidden",
            border: `4px solid ${COR.borda}`,
            boxShadow: "0 30px 80px rgba(0,0,0,0.6)",
            position: "relative",
            opacity: interpolate(frame, [0.3 * fps, 0.9 * fps], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp" }),
            scale: interpolate(frame, [0.3 * fps, 1.1 * fps], [0.94, 1], {
              extrapolateLeft: "clamp",
              extrapolateRight: "clamp",
              easing: Easing.out(Easing.cubic),
            }),
          }}
        >
          <Trecho de={marca("f1_construir") + 0.2} ate={marca("f1_construir") + 14} volume={0.45} zoom={[1, 1.04]} />
        </div>
      </AbsoluteFill>
      <Fala id="ideia" legenda={false} />
    </AbsoluteFill>
  );
};

// ---------------------------------------------------------------- 3. cultura
const Cartao: React.FC<{
  atraso: number;
  nome: string;
  cientifico: string;
  largura?: number;
  children: React.ReactNode;
}> = ({ atraso, nome, cientifico, largura = 480, children }) => (
  <Surge atraso={atraso} distancia={50}>
    <div
      style={{
        width: largura,
        padding: "26px 20px 24px",
        borderRadius: 24,
        backgroundColor: "rgba(37, 52, 35, 0.92)",
        border: `3px solid ${COR.borda}`,
        boxShadow: "0 20px 50px rgba(0,0,0,0.45)",
        display: "flex",
        flexDirection: "column",
        alignItems: "center",
        gap: 10,
      }}
    >
      <div style={{ height: 230, display: "flex", alignItems: "flex-end", justifyContent: "center" }}>{children}</div>
      <div style={{ fontSize: 46, fontWeight: 700 }}>{nome}</div>
      <div style={{ fontSize: 28, fontStyle: "italic", color: COR.textoFraco }}>{cientifico}</div>
    </div>
  </Surge>
);

export const Cultura: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  // os animais sobem para abrir espaço para as árvores
  const subida = interpolate(frame, [6.0 * fps, 6.8 * fps], [0, -150], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
    easing: Easing.inOut(Easing.cubic),
  });
  const escalaAnimais = interpolate(frame, [6.0 * fps, 6.8 * fps], [1, 0.82], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
    easing: Easing.inOut(Easing.cubic),
  });
  return (
    <AbsoluteFill style={{ backgroundColor: COR.fundo }}>
      <Trecho de={marca("f3_noite") + 2} ate={marca("f3_noite") + 15.5} volume={0} zoom={[1.15, 1.25]} filtro="blur(12px) brightness(0.5)" />
      <Veu opacidade={0.4} />
      <AbsoluteFill style={{ ...centro, flexDirection: "column", gap: 40 }}>
        <div style={{ display: "flex", flexDirection: "column", alignItems: "center", gap: 40, translate: `0px ${subida}px`, scale: escalaAnimais }}>
          <Surge atraso={0.3}>
            <div style={kicker}>Símbolos do Cerrado</div>
          </Surge>
          <div style={{ display: "flex", gap: 40, alignItems: "flex-end" }}>
            <Cartao atraso={2.8} nome="Lobo-guará" cientifico="Chrysocyon brachyurus">
              <Sprite arquivo="lobo_guara_parado.png" quadros={6} largura={64} altura={42} escala={5} />
            </Cartao>
            <Cartao atraso={3.6} nome="Tamanduá-bandeira" cientifico="Myrmecophaga tridactyla" largura={560}>
              <Sprite arquivo="tamandua_bandeira_parado.png" quadros={12} largura={96} altura={35} escala={5} />
            </Cartao>
            <Cartao atraso={4.9} nome="Tatu-canastra" cientifico="Priodontes maximus">
              <Sprite arquivo="tatu_canastra_parado.png" quadros={8} largura={64} altura={30} escala={5} />
            </Cartao>
          </div>
        </div>
      </AbsoluteFill>
      <AbsoluteFill style={{ ...centro, justifyContent: "flex-end", paddingBottom: 90 }}>
        <div style={{ display: "flex", gap: 40, alignItems: "flex-end" }}>
          <Surge atraso={8.5} distancia={40}>
            <Arvore arquivo="ipe_amarelo.png" nome="Ipê-amarelo" />
          </Surge>
          <Surge atraso={9.2} distancia={40}>
            <Arvore arquivo="pequi.png" nome="Pequi" />
          </Surge>
        </div>
      </AbsoluteFill>
      <Fala id="cultura" legenda={false} />
    </AbsoluteFill>
  );
};

const Arvore: React.FC<{ arquivo: string; nome: string }> = ({ arquivo, nome }) => (
  <div
    style={{
      display: "flex",
      alignItems: "center",
      gap: 22,
      padding: "14px 34px 14px 18px",
      borderRadius: 22,
      backgroundColor: "rgba(37, 52, 35, 0.92)",
      border: `3px solid ${COR.ambar}`,
    }}
  >
    <Sprite arquivo={arquivo} quadros={1} largura={48} altura={48} escala={3.4} />
    <div style={{ fontSize: 46, fontWeight: 700 }}>{nome}</div>
  </div>
);

// ---------------------------------------------------------------- 4. ensina
export const Ensina: React.FC = () => (
  <AbsoluteFill>
    {/* a ficha fica parada na tela: meia velocidade e zoom lento sobre ela */}
    <Trecho
      de={marca("f1_ficha") + 0.9}
      ate={marca("f1_animal") - 0.6}
      volume={0}
      zoom={[1.05, 1.32]}
      origem="30% 48%"
      velocidade={0.48}
    />
    <Fala id="ensina" />
  </AbsoluteFill>
);

// ---------------------------------------------------------------- 5. objetivo
const NOS = [
  { nome: "Cuidados", ang: 180, t: 5.5 },
  { nome: "Bem-estar", ang: 270, t: 5.9 },
  { nome: "Visitantes", ang: 0, t: 6.6 },
  { nome: "Receita", ang: 90, t: 8.6 },
] as const;

export const Objetivo: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const raio = 300;
  const cx = 960;
  const cy = 560;
  const circunf = 2 * Math.PI * raio;
  const desenho = interpolate(frame, [5.3 * fps, 9.4 * fps], [0, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
    easing: Easing.inOut(Easing.quad),
  });
  const saidaTitulos = interpolate(frame, [4.3 * fps, 4.9 * fps], [1, 0], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });
  return (
    <AbsoluteFill style={{ backgroundColor: COR.fundo }}>
      <Trecho de={marca("f1_rodada2")} ate={marca("f1_rodada2") + 13} volume={0} zoom={[1.1, 1.18]} filtro="blur(14px) brightness(0.42)" />
      {/* parte 1: as três palavras */}
      <AbsoluteFill style={{ ...centro, flexDirection: "column", gap: 30, opacity: saidaTitulos }}>
        <Surge atraso={0.3}>
          <div style={kicker}>O desafio</div>
        </Surge>
        <div style={{ display: "flex", gap: 30 }}>
          <Surge atraso={2.2}><Chip>Bem-estar</Chip></Surge>
          <Surge atraso={3.0}><Chip>Orçamento</Chip></Surge>
          <Surge atraso={3.6}><Chip>Visitação</Chip></Surge>
        </div>
      </AbsoluteFill>
      {/* parte 2: o ciclo */}
      <AbsoluteFill style={{ fontFamily: FONTE, color: COR.texto }}>
        <svg width={1920} height={1080} style={{ position: "absolute" }}>
          <circle
            cx={cx}
            cy={cy}
            r={raio}
            fill="none"
            stroke={COR.ambar}
            strokeWidth={10}
            strokeLinecap="round"
            strokeDasharray={circunf}
            strokeDashoffset={circunf * (1 - desenho)}
            transform={`rotate(180 ${cx} ${cy})`}
            opacity={0.9}
          />
        </svg>
        {NOS.map((n) => {
          const rad = (n.ang * Math.PI) / 180;
          const x = cx + raio * Math.cos(rad);
          const y = cy + raio * Math.sin(rad);
          const ativo = interpolate(frame, [n.t * fps, (n.t + 0.35) * fps], [0, 1], {
            extrapolateLeft: "clamp",
            extrapolateRight: "clamp",
          });
          return (
            <div
              key={n.nome}
              style={{
                position: "absolute",
                left: x,
                top: y,
                translate: "-50% -50%",
                padding: "18px 34px",
                borderRadius: 999,
                fontSize: 46,
                fontWeight: 700,
                backgroundColor: COR.painel,
                border: `4px solid ${COR.ambarClaro}`,
                boxShadow: "0 12px 36px rgba(0,0,0,0.55)",
                opacity: ativo,
                scale: interpolate(ativo, [0, 1], [0.7, 1], { easing: Easing.out(Easing.back(1.6)) }),
              }}
            >
              {n.nome}
            </div>
          );
        })}
        <div
          style={{
            position: "absolute",
            left: cx,
            top: cy,
            translate: "-50% -50%",
            width: 330,
            textAlign: "center",
            fontSize: 36,
            color: COR.textoFraco,
            lineHeight: 1.3,
            opacity: interpolate(frame, [9.4 * fps, 10 * fps], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp" }),
          }}
        >
          conservação e visitação <b style={{ color: COR.ambarClaro }}>andam juntas</b>
        </div>
      </AbsoluteFill>
      <Fala id="objetivo" legenda={false} />
    </AbsoluteFill>
  );
};

// ---------------------------------------------------------------- 6. fase 1
export const Fase1: React.FC = () => {
  const { fps } = useVideoConfig();
  return (
    <AbsoluteFill>
      <Series>
        <Series.Sequence name="Constrói o recinto" durationInFrames={Math.round(5.9 * fps)}>
          <Trecho de={marca("f1_construir") + 0.3} ate={marca("f1_construir") + 6.2} zoom={[1.0, 1.06]} origem="30% 45%" />
        </Series.Sequence>
        <Series.Sequence name="Escolhe os cuidados" durationInFrames={Math.round(6.6 * fps)}>
          <Trecho de={marca("f1_rodada2")} ate={marca("f1_rodada2") + 6.6} zoom={[1.12, 1.18]} origem="80% 55%" />
        </Series.Sequence>
      </Series>
      <Fala id="fase1" />
    </AbsoluteFill>
  );
};

// ---------------------------------------------------------------- 7. rodada
export const Rodada: React.FC = () => {
  const { fps } = useVideoConfig();
  return (
    <AbsoluteFill>
      <Series>
        <Series.Sequence name="Anoitecer e contas" durationInFrames={Math.round(3.2 * fps)}>
          <Trecho de={marca("f1_noite") + 0.9} ate={marca("f1_noite") + 4.1} zoom={[1.0, 1.05]} />
        </Series.Sequence>
        <Series.Sequence name="Amanhecer e visitantes" durationInFrames={Math.round(4.9 * fps)}>
          <Trecho de={marca("f1_amanhecer")} ate={marca("f1_amanhecer") + 4.9} zoom={[1.1, 1.2]} origem="35% 60%" />
        </Series.Sequence>
      </Series>
      <Fala id="rodada" />
    </AbsoluteFill>
  );
};

// ---------------------------------------------------------------- 8. vitória
export const Vitoria: React.FC = () => (
  <AbsoluteFill>
    <Trecho de={marca("f1_vitoria") + 0.4} ate={marca("f1_vitoria") + 7.4} volume={0.7} zoom={[1.0, 1.08]} />
    <Fala id="vitoria" />
  </AbsoluteFill>
);

// ---------------------------------------------------------------- 9. gancho
const Interrogacao: React.FC<{ texto: string }> = ({ texto }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  return (
    <AbsoluteFill style={{ ...centro }}>
      <div
        style={{
          fontSize: 120,
          fontWeight: 700,
          color: COR.ambarClaro,
          textShadow: "0 8px 40px rgba(0,0,0,0.8)",
          opacity: interpolate(frame, [0.2 * fps, 0.6 * fps], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp" }),
          scale: interpolate(frame, [0.2 * fps, 0.8 * fps], [1.3, 1], {
            extrapolateLeft: "clamp",
            extrapolateRight: "clamp",
            easing: Easing.out(Easing.cubic),
          }),
        }}
      >
        {texto}
      </div>
    </AbsoluteFill>
  );
};

export const Gancho: React.FC = () => {
  const { fps } = useVideoConfig();
  return (
    <AbsoluteFill style={{ backgroundColor: "black" }}>
      <Series>
        <Series.Sequence name="Refúgio começando" durationInFrames={Math.round(2.9 * fps)}>
          <Trecho de={marca("f1_amanhecer") + 1.2} ate={marca("f1_amanhecer") + 4.1} volume={0.3} zoom={[1.0, 1.08]} filtro="brightness(0.85)" />
        </Series.Sequence>
        <Series.Sequence name="Fase 2" durationInFrames={Math.round(2.4 * fps)}>
          <Trecho de={marca("f2_tamandua") + 5.4} ate={marca("f2_tamandua") + 7.8} volume={0.3} zoom={[1.3, 1.42]} origem="30% 75%" filtro="brightness(0.45) saturate(0.6)" />
          <Selo atraso={0.1}>Fase 2</Selo>
          <Interrogacao texto="?" />
        </Series.Sequence>
        <Series.Sequence name="Fase 3" durationInFrames={Math.round(4.8 * fps)}>
          <Trecho de={marca("f3_noite") - 2.5} ate={marca("f3_noite") + 2.3} volume={0.3} zoom={[1.25, 1.4]} origem="40% 35%" filtro="brightness(0.55) saturate(0.75)" />
          <Selo atraso={0.1}>Fase 3</Selo>
          <Interrogacao texto="?" />
        </Series.Sequence>
      </Series>
      <Fala id="gancho" />
    </AbsoluteFill>
  );
};

// ---------------------------------------------------------------- 10. chamada
export const Chamada: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps, durationInFrames } = useVideoConfig();
  return (
    <AbsoluteFill style={{ backgroundColor: COR.fundo }}>
      <Trecho de={marca("f3_noite") + 6} ate={marca("f3_noite") + 14} volume={0} zoom={[1.15, 1.22]} filtro="blur(10px) brightness(0.5)" />
      <Veu opacidade={0.45} />
      <AbsoluteFill style={{ ...centro, flexDirection: "column", gap: 28 }}>
        <Surge atraso={0.3}>
          <div style={{ fontSize: 124, fontWeight: 700 }}>Refúgio do Cerrado</div>
        </Surge>
        <Surge atraso={1.6}>
          <div style={{ fontSize: 52, color: COR.textoFraco }}>Jogue grátis, direto no navegador</div>
        </Surge>
        <Surge atraso={2.4}>
          <div
            style={{
              marginTop: 12,
              padding: "20px 48px",
              borderRadius: 999,
              backgroundColor: COR.ambar,
              color: COR.fundo,
              fontSize: 68,
              fontWeight: 700,
              boxShadow: "0 16px 50px rgba(0,0,0,0.5)",
            }}
          >
            rdc.ocnaibill.dev
          </div>
        </Surge>
      </AbsoluteFill>
      <AbsoluteFill style={{ ...centro, justifyContent: "flex-end", paddingBottom: 70 }}>
        <Surge atraso={3.2}>
          <div style={{ fontSize: 30, color: COR.textoFraco, textAlign: "center", lineHeight: 1.5 }}>
            Bianco da Costa Oliveira · Jhon Wilker · Gabriel Domingos
            <br />
            Projeto Aplicado VII — Jogos Digitais · UnDF · 2026
          </div>
        </Surge>
      </AbsoluteFill>
      {/* fade para preto no fim */}
      <AbsoluteFill
        style={{
          backgroundColor: "black",
          opacity: interpolate(frame, [durationInFrames - 0.8 * fps, durationInFrames - 1], [0, 1], {
            extrapolateLeft: "clamp",
            extrapolateRight: "clamp",
          }),
        }}
      />
      <Fala id="chamada" legenda={false} />
    </AbsoluteFill>
  );
};

