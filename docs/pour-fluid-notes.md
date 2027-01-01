# Pour and fluid: what to change and why

Written after studying the reference screenshots (Sort Colors) and building
`tests/liquid_study.tscn`, a sketch that renders three fluids side by side:
water, juice, gel.

## What the reference actually does

- The stream is a thin, near-vertical ribbon with a bright core and slightly
  darker edges. Its width barely changes over the fall.
- It does not visibly break into droplets; the fall is short enough that the
  stream stays a rope from lip to surface.
- Where it meets the surface there is a small crown of droplets and a shallow
  crater, not a burst.
- The surface in the target rises as a flat top with a ripple at the walls, and
  the crater closes as the pour ends.
- The liquid in the tipped tube pools at the mouth end, level with the ground,
  and drops as the pour goes on.

## What a real liquid does, in the order you see it

1. **At the lip.** The liquid rounds over the edge and leaves as a sheet or a
   rope, not a line. Surface tension pulls it into the narrowest shape it can
   hold, so the stream is thin where it starts.
2. **As it falls.** It accelerates, and by continuity the cross-section shrinks:
   `w(y) = w0 * sqrt(v0 / v(y))` with `v(y) = sqrt(v0^2 + 2 g y)`. Over a short
   fall the change is small; over a long one the stream visibly thins.
3. **Break-up.** Past a few centimetres the stream is unstable (Plateau-Rayleigh)
   and pinches into droplets whose spacing grows with speed. Thin, low-viscosity
   liquid breaks early; thick liquid does not break at all and lands as a rope.
4. **At the surface.** The stream punches a crater, throws a crown of droplets,
   and the crater closes. A ripple runs out to the walls and dies.
5. **The level.** It rises in steps, with a small overshoot and settle, and the
   surface curves up at the glass (meniscus).
6. **Viscosity** changes all of the above: a gel falls as a slow thick rope with
   a rounded head, no break-up and no splash; water is thin, fast, breaks and
   splashes.

## What our game does now

- `PourStream` draws a fixed-width quadratic bow. No taper, no core, no edges.
- The splash is a `DropParticle.burst` fired once when the pour completes, not
  where the stream meets the surface.
- The level in the target jumps a whole layer per unit poured; the surface wave
  only gets a small amplitude bump.
- The level in the pouring tube drains, but the fill is drawn from the closed
  end, so when the tube is tipped the liquid sits at the wrong end.

## What I would change, in order

1. **Stream as a shape, not a line.** Sample the stream as a polygon with a
   width function (taper by continuity), a 2 px bright core and slightly darker
   edges. Cheap: one `_draw` change in `PourStream`, no new assets.
2. **Splash at the contact point.** Move the burst to the point where the
   stream meets the surface, fire 4-6 crown droplets that arc out and fall back,
   and draw a crater dip in the surface that closes over ~0.25 s.
3. **Surface that responds.** Ripple amplitude keyed to the pour, a meniscus
   line where the liquid meets the glass, and a short overshoot-and-settle on
   the level instead of a hard step.
4. **Viscosity per colour.** Give each palette colour a viscosity 0..1 and drive
   four things from it: stream width, taper, break distance and splash count.
   This is what makes colours feel different, and it is one lookup table plus
   four parameters.
5. **Liquid inside the tipped tube.** Draw it as a body that stays level with the
   ground inside the tilted glass and pools at the mouth, instead of filling from
   the closed end.
6. **Break-up last.** It only reads if the tube holds high above the target. With
   the current short gap it would be invisible, so it is worth building only
   after the gap and the tube shape are settled.

Steps 1-3 are the visible win and are contained to `PourStream` and the pour
animation. Step 4 is what makes the fluids feel designed rather than uniform.
Steps 5-6 depend on the tube redesign question.
