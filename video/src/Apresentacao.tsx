import { Audio } from "@remotion/media";
import { linearTiming, TransitionSeries } from "@remotion/transitions";
import { fade } from "@remotion/transitions/fade";
import { interpolate, staticFile, useVideoConfig } from "remotion";
import { duracaoCena, TRANSICAO } from "./base";
import { Abertura, Chamada, Cultura, Ensina, Fase1, Gancho, Ideia, Objetivo, Rodada, Vitoria } from "./cenas";

/**
 * Vídeo de apresentação do Refúgio do Cerrado (~1 min 30 s).
 * A duração de cada cena vem da narração (src/narracao.json, gerado por
 * scripts/gerar_narracao.py); os trechos do jogo vêm de src/marcas.json.
 */
export const Apresentacao: React.FC = () => {
  const { fps } = useVideoConfig();
  const t = (id: Parameters<typeof duracaoCena>[0]) => Math.round(duracaoCena(id) * fps);
  const transicao = <TransitionSeries.Transition presentation={fade()} timing={linearTiming({ durationInFrames: Math.round(TRANSICAO * fps) })} />;
  return (
    <>
      <TransitionSeries name="Cenas">
        <TransitionSeries.Sequence name="1. Abertura: o Cerrado" durationInFrames={t("abertura")}>
          <Abertura />
        </TransitionSeries.Sequence>
        {transicao}
        <TransitionSeries.Sequence name="2. A ideia" durationInFrames={t("ideia")}>
          <Ideia />
        </TransitionSeries.Sequence>
        {transicao}
        <TransitionSeries.Sequence name="3. Animais e árvores" durationInFrames={t("cultura")}>
          <Cultura />
        </TransitionSeries.Sequence>
        {transicao}
        <TransitionSeries.Sequence name="4. O que ensina" durationInFrames={t("ensina")}>
          <Ensina />
        </TransitionSeries.Sequence>
        {transicao}
        <TransitionSeries.Sequence name="5. O desafio" durationInFrames={t("objetivo")}>
          <Objetivo />
        </TransitionSeries.Sequence>
        {transicao}
        <TransitionSeries.Sequence name="6. Fase 1" durationInFrames={t("fase1")}>
          <Fase1 />
        </TransitionSeries.Sequence>
        {transicao}
        <TransitionSeries.Sequence name="7. A rodada" durationInFrames={t("rodada")}>
          <Rodada />
        </TransitionSeries.Sequence>
        {transicao}
        <TransitionSeries.Sequence name="8. Vitória" durationInFrames={t("vitoria")}>
          <Vitoria />
        </TransitionSeries.Sequence>
        {transicao}
        <TransitionSeries.Sequence name="9. Gancho: fases 2 e 3" durationInFrames={t("gancho")}>
          <Gancho />
        </TransitionSeries.Sequence>
        {transicao}
        <TransitionSeries.Sequence name="10. Chamada" durationInFrames={t("chamada")}>
          <Chamada />
        </TransitionSeries.Sequence>
      </TransitionSeries>
      <Musica />
    </>
  );
};

/** Tema "Noite Estrelada" do jogo em loop, baixo, com entrada e saída suaves. */
const Musica: React.FC = () => {
  const { fps, durationInFrames } = useVideoConfig();
  return (
    <Audio
      name="Música: Noite Estrelada"
      src={staticFile("audio/musica_noite.mp3")}
      loop
      volume={(f) =>
        interpolate(f, [0, 1.5 * fps, durationInFrames - 2.5 * fps, durationInFrames - 1], [0, 0.22, 0.22, 0], {
          extrapolateLeft: "clamp",
          extrapolateRight: "clamp",
        })
      }
    />
  );
};
