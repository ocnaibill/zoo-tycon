import { Composition } from "remotion";
import { Apresentacao } from "./Apresentacao";
import { duracaoTotal } from "./base";

export const RemotionRoot: React.FC = () => {
  return (
    <Composition
      id="Apresentacao"
      component={Apresentacao}
      durationInFrames={duracaoTotal(30)}
      fps={30}
      width={1920}
      height={1080}
    />
  );
};
