import { loadFont } from "@remotion/fonts";
import { Audio, Video } from "@remotion/media";
import type React from "react";
import {
  AbsoluteFill,
  Easing,
  interpolate,
  Sequence,
  staticFile,
  useCurrentFrame,
  useVideoConfig,
} from "remotion";
import narracao from "./narracao.json";
import marcas from "./marcas.json";

// ---------------------------------------------------------------- identidade
// Mesma paleta e fonte da interface do jogo (scripts/TemaUI.gd).
export const COR = {
  fundo: "#1b2518",
  painel: "#253423",
  painelClaro: "#30452b",
  texto: "#f4ecd5",
  textoFraco: "#c7d1ad",
  ambar: "#db9e38",
  ambarClaro: "#fac761",
  verde: "#7ab861",
  borda: "#617a47",
};

export const FONTE = "Atkinson Hyperlegible";
loadFont({ family: FONTE, url: staticFile("fontes/AtkinsonHyperlegible-Regular.ttf"), weight: "400" });
loadFont({ family: FONTE, url: staticFile("fontes/AtkinsonHyperlegible-Bold.ttf"), weight: "700" });

// ---------------------------------------------------------------- tempo
export type IdSegmento =
  | "abertura" | "ideia" | "cultura" | "ensina" | "objetivo"
  | "fase1" | "rodada" | "vitoria" | "gancho" | "chamada";

type Segmento = { id: IdSegmento; legenda: string; duracao: number };
const SEGMENTOS = narracao as Segmento[];

export const segmento = (id: IdSegmento): Segmento => {
  const s = SEGMENTOS.find((x) => x.id === id);
  if (!s) throw new Error(`segmento ausente em narracao.json: ${id}`);
  return s;
};

/** A fala entra um pouco depois do início da cena. */
export const ATRASO_FALA = 0.45;
/** Respiro depois da fala antes da próxima cena. */
const RESPIRO = 0.9;
/** Duração das transições entre cenas (sobrepõem as cenas vizinhas). */
export const TRANSICAO = 0.5;

/** Duração mínima de algumas cenas, para o trecho do jogo respirar. */
const MINIMO: Partial<Record<IdSegmento, number>> = { objetivo: 11.8, vitoria: 6.2, chamada: 7.5 };

export const duracaoCena = (id: IdSegmento): number =>
  Math.max(segmento(id).duracao + ATRASO_FALA + RESPIRO, MINIMO[id] ?? 0);

export const ORDEM: IdSegmento[] = [
  "abertura", "ideia", "cultura", "ensina", "objetivo",
  "fase1", "rodada", "vitoria", "gancho", "chamada",
];

export const duracaoTotal = (fps: number): number => {
  const cenas = ORDEM.reduce((t, id) => t + Math.round(duracaoCena(id) * fps), 0);
  return cenas - (ORDEM.length - 1) * Math.round(TRANSICAO * fps);
};

// ---------------------------------------------------------------- gravação do jogo
export type Marca = keyof typeof marcas.marcas;
/** Início (em segundos) de um momento gravado por GravarApresentacao.gd. */
export const marca = (m: Marca): number => marcas.marcas[m][0];

const GRAVACAO = staticFile("gravacao/jogo.mp4");

/**
 * Trecho da gravação do jogo, de `de` a `ate` (segundos do arquivo), com um leve
 * zoom lento. `volume` é o dos efeitos sonoros do jogo; o trecho dura
 * (ate - de) / velocidade na linha do tempo.
 */
export const Trecho: React.FC<{
  de: number;
  ate: number;
  volume?: number;
  zoom?: [number, number];
  origem?: string;
  filtro?: string;
  /** < 1 desacelera o trecho (ex.: 0,5 = metade da velocidade). */
  velocidade?: number;
}> = ({ de, ate, volume = 0.55, zoom = [1, 1.05], origem = "50% 50%", filtro, velocidade = 1 }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const duracao = Math.round(((ate - de) / velocidade) * fps);
  return (
    <AbsoluteFill style={{ overflow: "hidden", backgroundColor: COR.fundo }}>
      <Video
        src={GRAVACAO}
        trimBefore={Math.round(de * fps)}
        trimAfter={Math.round(ate * fps)}
        volume={volume}
        playbackRate={velocidade}
        style={{
          width: "100%",
          height: "100%",
          transformOrigin: origem,
          filter: filtro,
          scale: interpolate(frame, [0, duracao], zoom, {
            extrapolateLeft: "clamp",
            extrapolateRight: "clamp",
            easing: Easing.inOut(Easing.quad),
          }),
        }}
      />
    </AbsoluteFill>
  );
};

// ---------------------------------------------------------------- fala e legenda
/**
 * Narração do segmento e legenda sincronizada. A legenda é dividida em frases e
 * cada frase fica na tela por um tempo proporcional ao seu tamanho.
 */
export const Fala: React.FC<{ id: IdSegmento; legenda?: boolean }> = ({ id, legenda = true }) => {
  const { fps } = useVideoConfig();
  const s = segmento(id);
  return (
    <Sequence name={`Fala: ${id}`} from={Math.round(ATRASO_FALA * fps)} layout="none">
      <AudioFala id={id} />
      {legenda ? <Legenda texto={s.legenda} duracao={s.duracao} /> : null}
    </Sequence>
  );
};

const AudioFala: React.FC<{ id: IdSegmento }> = ({ id }) => (
  <Audio src={staticFile(`narracao/${id}.wav`)} volume={1} />
);

const frases = (texto: string): string[] =>
  texto.match(/[^.!?:]+[.!?:]+(\s|$)|[^.!?:]+$/g)?.map((f) => f.trim()).filter(Boolean) ?? [texto];

const Legenda: React.FC<{ texto: string; duracao: number }> = ({ texto, duracao }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const partes = frases(texto);
  const total = partes.reduce((t, p) => t + p.length, 0);
  let inicio = 0;
  const janelas = partes.map((p) => {
    const fim = inicio + (p.length / total) * duracao * fps;
    const j = { p, de: inicio, ate: fim };
    inicio = fim;
    return j;
  });
  const atual = janelas.find((j) => frame >= j.de && frame < j.ate) ?? janelas[janelas.length - 1];
  const visivel = frame < duracao * fps + 0.6 * fps;
  if (!visivel) return null;
  return (
    <AbsoluteFill style={{ justifyContent: "flex-end", alignItems: "center", paddingBottom: 64 }}>
      <div
        style={{
          maxWidth: 1500,
          padding: "16px 34px",
          borderRadius: 18,
          backgroundColor: "rgba(16, 22, 14, 0.82)",
          border: `2px solid ${COR.borda}`,
          color: COR.texto,
          fontFamily: FONTE,
          fontSize: 44,
          lineHeight: 1.25,
          textAlign: "center",
          opacity: interpolate(frame - atual.de, [0, 5], [0.4, 1], {
            extrapolateLeft: "clamp",
            extrapolateRight: "clamp",
          }),
        }}
      >
        {atual.p}
      </div>
    </AbsoluteFill>
  );
};

// ---------------------------------------------------------------- textos
/** Selo pequeno no canto (ex.: "Fase 1 — Primeiro acolhimento"). */
export const Selo: React.FC<{ children: React.ReactNode; atraso?: number }> = ({ children, atraso = 0 }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  return (
    <AbsoluteFill style={{ padding: "90px 100px", alignItems: "flex-start" }}>
      <div
        style={{
          padding: "14px 28px",
          borderRadius: 14,
          backgroundColor: COR.painel,
          border: `3px solid ${COR.ambar}`,
          color: COR.ambarClaro,
          fontFamily: FONTE,
          fontWeight: 700,
          fontSize: 40,
          boxShadow: "0 10px 30px rgba(0,0,0,0.45)",
          opacity: interpolate(frame, [atraso * fps, (atraso + 0.4) * fps], [0, 1], {
            extrapolateLeft: "clamp",
            extrapolateRight: "clamp",
          }),
          translate: interpolate(frame, [atraso * fps, (atraso + 0.5) * fps], ["-40px 0px", "0px 0px"], {
            extrapolateLeft: "clamp",
            extrapolateRight: "clamp",
            easing: Easing.out(Easing.cubic),
          }),
        }}
      >
        {children}
      </div>
    </AbsoluteFill>
  );
};

/** Aparece (opacidade + subida) a partir de `atraso` segundos. */
export const Surge: React.FC<{
  atraso: number;
  children: React.ReactNode;
  style?: React.CSSProperties;
  distancia?: number;
}> = ({ atraso, children, style, distancia = 30 }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  return (
    <div
      style={{
        ...style,
        opacity: interpolate(frame, [atraso * fps, (atraso + 0.45) * fps], [0, 1], {
          extrapolateLeft: "clamp",
          extrapolateRight: "clamp",
        }),
        translate: interpolate(frame, [atraso * fps, (atraso + 0.6) * fps], [`0px ${distancia}px`, "0px 0px"], {
          extrapolateLeft: "clamp",
          extrapolateRight: "clamp",
          easing: Easing.out(Easing.cubic),
        }),
      }}
    >
      {children}
    </div>
  );
};

/** Escurece e desfoca o fundo para o texto ficar legível. */
export const Veu: React.FC<{ opacidade?: number }> = ({ opacidade = 0.62 }) => (
  <AbsoluteFill
    style={{
      background: `radial-gradient(ellipse at center, rgba(16,22,14,${opacidade * 0.75}) 0%, rgba(12,16,10,${opacidade + 0.2}) 100%)`,
    }}
  />
);

/** Sprite animado a partir de uma folha horizontal de quadros (pixel art). */
export const Sprite: React.FC<{
  arquivo: string;
  quadros: number;
  largura: number;
  altura: number;
  escala: number;
  fpsAnim?: number;
}> = ({ arquivo, quadros, largura, altura, escala, fpsAnim = 8 }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const q = Math.floor((frame / fps) * fpsAnim) % quadros;
  return (
    <div
      style={{
        width: largura * escala,
        height: altura * escala,
        backgroundImage: `url(${staticFile(`arte/${arquivo}`)})`,
        backgroundSize: `${largura * quadros * escala}px ${altura * escala}px`,
        backgroundPosition: `${-q * largura * escala}px 0px`,
        imageRendering: "pixelated",
      }}
    />
  );
};
