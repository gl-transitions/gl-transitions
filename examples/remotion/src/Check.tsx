import { AbsoluteFill, Img, Sequence, staticFile, useCurrentFrame } from "remotion";
import { linearTiming, TransitionSeries } from "@remotion/transitions";
import { glTransition } from "@gl-transitions/remotion";
import transitions from "gl-transitions";

// Every transition in turn, from `from.png` to `to.png`: the images of the GLSL reference renders
// (scripts/write-images.mjs). Each one fills its scenes, TRANSITION frames with linear timing, so
// transition k shows progress p at frame TRANSITION * (k + p): frames 1, 3, 5, 7 and 9 of each
// are the progress values of the reference strips (0.1 … 0.9). See scripts/check.mjs.
//
// Only the active transition is mounted for the current frame: putting hundreds of transitions in
// a single TransitionSeries nests their React fibers deeply enough to overflow V8's call stack.

export const TRANSITION = 10;

const Scene = ({ image }: { image: string }) => (
  <AbsoluteFill>
    <Img src={staticFile(image)} style={{ width: "100%", height: "100%" }} />
  </AbsoluteFill>
);

export const Check = () => {
  const frame = useCurrentFrame();
  const index = Math.min(Math.max(Math.floor(frame / TRANSITION), 0), transitions.length - 1);
  const { name, textures: needed } = transitions[index];
  const textures = Object.fromEntries(needed.map((t) => [t, staticFile("extra.png")]));

  return (
    <Sequence key={name} from={index * TRANSITION} durationInFrames={TRANSITION}>
      <TransitionSeries>
        <TransitionSeries.Sequence durationInFrames={TRANSITION}>
          <Scene image="from.png" />
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition
          presentation={glTransition({ name, textures })}
          timing={linearTiming({ durationInFrames: TRANSITION })}
        />
        <TransitionSeries.Sequence durationInFrames={TRANSITION}>
          <Scene image="to.png" />
        </TransitionSeries.Sequence>
      </TransitionSeries>
    </Sequence>
  );
};
