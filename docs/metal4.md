# Metal 4 on this Mac: what it is, what a port would take

A spike from 21 December 2026, for the maintainers of the renderer (`render/gfx.h`,
`render::gfx::Device`). The question: this Mac reports `Metal Support: Metal 4` — what would a
backend on it take and give, before anyone starts it? Nothing here is a port, and nothing of
the engine was changed for it. Everything that was run or read is marked `run` or `read`; what
is concluded is marked `inferred` or `a guess`. The lab (the program, the probes, the notes with
every error text) was kept under this machine's `/tmp` and is not in the repository; this file
stands alone.

The machine: MacBook Pro 14-inch, Apple M5 chip (10-core CPU: 4 performance and 6 efficiency
cores, 10-core GPU), 24 GB, macOS 27.0.1, Xcode's SDK 27.3 (`run`: `xcrun --show-sdk-version`).
The game's Metal backend that exists today is `render/gfx_metal.mm` (2,408 lines, the classic
Metal API, shaders HLSL → DXC → SPIR-V → SPIRV-Cross → MSL), as this fork's pull request 27
brings it; the lines named below are its.

## 1. What Metal 4 is here

- Metal 4 is a second family of API surface inside the same `Metal.framework`: thirty-one
  `MTL4*.h` headers next to the classic ones (`read`: directory listing of
  `Metal.framework/Headers`). Its minimum is macOS 26.0 — every `MTL4` declaration carries
  `API_AVAILABLE(macos(26.0))`, except four: three compute-pipeline properties (forward
  progress, contention relief, persistent-kernel optimization) and a `copyFromTensor:` method,
  which need 27.0; the MSL 4.1 language version is marked 27.0 too, in `MTLLibrary.h`
  (`read`: grep over the headers). This Mac (27.0.1) has all of it.
- It is not a different framework or a different device: the same `id<MTLDevice>` hands out the
  Metal 4 objects (`newMTL4CommandQueue`, `newCommandAllocator`, `newCommandBuffer` (note: on
  the device), `newArgumentTableWithDescriptor:`, `newCompilerWithDescriptor:`,
  `newArchiveWithURL:` — `read`: `MTLDevice.h:1382-1491`).
- What does not mix: queues, command buffers and encoders are separate types. A classic
  command buffer has no method that takes an `MTL4RenderPassDescriptor` (`run`: the dynamic
  call returns nil); the `MTL4` encoders have none of the classic per-slot setters
  (`read`: grep over `MTL4*.h`). What does cross: shader libraries and pipeline states. The
  Metal 4 compiler returns the classic `id<MTLLibrary>` and
  `id<MTLRenderPipelineState>` types (`read`: `MTL4Compiler.h`), a library compiled by the
  classic device call builds an MTL4 pipeline that draws correctly (`run`: main spike, test B),
  and a classic-compiler pipeline state with no resource bindings runs on an MTL4 encoder and
  draws (`run`: mix test B2). So a port shares its compiled shaders; it cannot share its
  command stream.
- The old API is not withdrawn: the classic family keeps working, and none of the engine's
  own calls carries a deprecation mark (`read`: the marks on `MTLCommandQueue`/
  `MTLRenderCommandEncoder` are a few old helpers — `insertDebugCaptureBoundary` (10.13),
  `textureBarrier`, the single-stage `useResource`/`useHeap` (13.0), and the store-action
  options, deprecated as no-ops on Apple Silicon in 27.0).

## 2. The mini-program

A program of 279 lines (`run`; not in the repository): offscreen, no window. Device → allocator → MTL4
queue → MTL4 compiler → one MSL 4.0 library (vertex, fragment, compute; one argument-table
struct `Table { constant Vin* tri [[id(0)]]; device float* out [[id(1)]];
texture2d<float> tex [[id(0)]]; sampler smp [[id(0)]]; }` passed by value to all three entry
points) → render and compute pipelines → one `MTL4CommandBuffer` that draws a triangle into an
8x8 private BGRA texture twice (second time from the same source compiled by the classic
device call), dispatches 16 compute threads sampling a 4x4 RGBA8 texture into a shared float
buffer, and copies both textures into shared buffers on the same compute encoder → commit with
a feedback-handler wait → prints the pixel grids and the buffer.

Commands (`run`; as they were run on that machine):

```
xcrun clang++ -fobjc-arc -std=c++17 -O2 -mmacosx-version-min=26.0 \
  -framework Metal -framework Foundation -o /tmp/fa-metal4/metal4_spike /tmp/fa-metal4/metal4_spike.mm
/tmp/fa-metal4/metal4_spike
```

Deployment target 26.0, the headers' minimum; the build is clean at it.

Results (`run`): triangle check PASS (center pixel `76 116 105`, corner black — the varying
and the texture sample both visible); the classic-compiled library drew an identical picture
through the MTL4 pipeline; the compute buffer matched the texture exactly, 16 of 16; exit 0.
Three launches timed (`run`): MSL 4.0 library compile 82.67 ms the first time a new text is
compiled, then 0.59–0.96 ms in later launches; render pipeline 0.8–1.9 ms; compute pipeline
0.05–0.09 ms; the whole frame's commit+wait 3–21 ms, its GPU window 1.5–17.9 ms — first-use
driver work dominates these last numbers; they are not steady-state figures. The 83 ms → 1 ms
drop for identical source across processes points at a driver-level shader cache
(`inferred`).

Pitfalls met on the way (`run`; details and error texts are in the lab's notes):

- `[[id(N)]]` is a struct-member attribute, not an entry-parameter attribute
  (`error: 'id' attribute only applies to non-static data members`). The argument table is
  one struct passed by value.
- Table slot ids must run densely from 0 within each kind. Sparse ids (a texture at `id(1)`
  with none at 0, buffers at 0 and 3) made the program crash with SIGSEGV — once in table
  setup once an index also exceeded the descriptor's count, otherwise inside the dispatch —
  with the compute silently writing nothing. Dense ids work (`run`; the exact rule inside the
  driver is `inferred`).
- An encoder used after `endEncoding` crashes with SIGSEGV, no exception (`run`; my own bug).
- The CPU waits through the commit's feedback handler (`MTL4CommitFeedback` gives `error`,
  `GPUStartTime`, `GPUEndTime`) or a shared event; `MTL4CommandBuffer` has no
  `waitUntilCompleted` and no status (`read`: header). The feedback arrived only after the GPU
  work, and results read after it were correct (`run`).
- Command allocators serve one command buffer at a time and need `reset` after its work
  (`read`: header; `run`: one allocator, one buffer, reset at the end).

## 3. The shaders for Metal 4

What the engine has (`read`: `render/gfx_metal.mm:244-339`): HLSL → DXC (`-spirv`,
`-fspv-target-env=vulkan1.3`) → SPIRV-Cross with `MSL_VERSION 3.1` (the library compiles the
result as MSL 3.2 on macOS 15+, else 3.1), macOS platform, a buffer-size buffer at slot 29, Y
flip, relaxed NaN checks; explicit `bind()` calls map Vulkan bindings onto MSL slots:
buffers 0..5, the scene acceleration structure at buffer 6, read-only images at texture slots
0..47, storage images at 48..63, samplers 0..5, the vertex stream at buffer 30. On-disk cache
of the MSL text keyed `fa-metal-3.1/5` plus the SPIRV-Cross revision (`read`: lines 233-242,
341-376).

What the installed SPIRV-Cross can do (`run`; build of 2026-12-02):

- It has no Metal 4 mode. `--help`/`--help-msl` name no Metal 4 and no argument tables; the
  newest workarounds in its help are Metal 3.1 era. `--msl-version 40000` is accepted silently
  (so is `99999`) and changes nothing in the output: the emitted MSL stays the discrete form
  `[[buffer(n)]]`, `[[texture(n)]]`, `[[sampler(n)]]`. Its only id-based mode is the classic
  `--msl-argument-buffers` (an app-filled `MTLArgumentBuffer`, not a Metal 4 argument table).
- What it cannot emit: the Metal 4 argument-table struct form, residency, any 4.0-only
  language feature. Nothing in the probed output names `__METAL_VERSION__`.
- The decisive experiment (`run`; `probe4.mm`): its discrete output, compiled as MSL 4.0 by
  the Metal 4 compiler, runs in an MTL4 pipeline and binds through an `MTL4ArgumentTable` at
  the very same indices — `[[buffer(0)]]` is table buffer slot 0, `[[texture(0)]]` texture
  slot 0, `[[sampler(0)]]` sampler slot 0 — 16 of 16 samples correct. The same source compiled
  as MSL 3.2 (today's engine output) also builds an MTL4 pipeline and binds correctly.
- So the shader pipeline needs no rewrite for Metal 4: keep DXC + SPIRV-Cross discrete output,
  keep the generated MSL, compile it through `MTL4Compiler` (`inferred` from the run above,
  not proven on the engine's full shader set — the engine's biggest shaders, with their
  depth/uint slot fixups at `read` `gfx_metal.mm:301-320`, were not fed through the MTL4
  compiler).
- What would change: the cache key (`fa-metal-3.1/5` → a metal4 key), and the compiler call
  (`Library()`'s classic `newLibraryWithSource:` → `MTL4Compiler newLibraryWithDescriptor:`,
  `run` in the spike). The Metal 4 compiler accepts MSL 3.1 and 3.2 source (`run`: mix test C,
  probe4 B), so the SPIRV-Cross version does not have to move.
- The slot layout itself fits Metal 4's argument-table caps exactly: buffers 0..30 → the cap
  is 31 slots (`MTL4ArgumentTable.h`: `maxBufferBindCount` ≤ 31); textures 0..63 ≤ 128;
  samplers 0..5 ≤ 16 (`read`; the caps are in the header, the engine's slot numbers are read
  from the code). Whether a table could take MORE than 31 buffer slots with the discrete form
  was not tested — the engine's highest buffer slot is 30, at the cap.

## 4. What Metal 4 could give this renderer, and what it could not

The measured facts of 20 December 2026 on this machine (the table is in the comment under this fork's issue 19; not re-run
here): a frame of the Remastered look at Retina on Metal takes 33.8 ms, of which the
processor's side (prepare and draw) is 3.5–4.5 ms and the rest is the card's; in the classic
look with MSAA 4x, Metal and Vulkan are equal; ray tracing took 62.7 ms a frame (one timed run).

- The frame is bound by the card, not by the processor: roughly 30 of 33.8 ms are GPU work.
  No API family makes the card draw faster. Metal 4's headline promises are all on the
  processor's side, and that side is 3.5–4.5 ms — at most about 13 % of the frame, and only
  part of it is encoding cost that an API change could touch. Even halving it gains about
  2 ms of 33.8 (`inferred`, from the numbers above).
- Lower CPU cost, bindless argument tables: the promise fits the engine's binding model — one
  argument table replaces the six buffer sets, the 48+16 texture sets, the sampler sets
  and the bytes calls (`read`: `gfx_metal.mm:1388-1457`, 1482, 1497-1499) with
  one `setArgumentTable` per draw. That could shrink the 3.5–4.5 ms somewhat. It matters
  little at 33.8 ms; it would matter at a 120 Hz budget (8.3 ms) or on weaker machines
  (`inferred`).
- The new compiler and binary archives against the compile hitches of about 0.5 s when looks
  switch: this is the one promise with a plausible user-visible win. The hitches are real on
  this machine — this fork's runs start slow on a first compile — but no number was recorded,
  and the 0.5 s is an estimate; my spike measured the driver already caching shader-library compiles
  across runs (83 ms first, ~1 ms after), so the hitches are most likely pipeline-state
  creation, which is exactly what `MTL4Archive` and `MTL4CompilerTaskOptions.lookupArchives`
  claim to cache, by a label lookup, across launches (`read`: `MTL4Compiler.h:75`,
  `MTL4Archive.h`). The engine already has the machinery this would hang on: a background
  pipeline worker and per-pipeline variant maps (`read`: `gfx_metal.mm:773-865`, 420, 705). But
  whether the 0.5 s is pipeline creation, and whether an archive removes it, is a guess until
  someone builds one pipeline with an archive and measures.
- Ray tracing at 62.7 ms a frame is card-bound two times over. Metal 4's ray-tracing surface
  here is the same classic acceleration-structure objects with MTL4-typed descriptors and the
  builds moved onto the compute encoder (`read`: `MTL4AccelerationStructure.h`,
  `MTL4ComputeCommandEncoder.h:686-832`) — I found no new speed mechanism in the headers
  (the `MTL4BinaryFunction`/intersection-function path serves pipeline-style ray tracing,
  which the engine does not use; its shaders trace inline with HLSL `RayQuery`, `read`:
  `render/gfx.h:26-27`). A guess: nothing there changes the 62.7 ms.
- What Metal 4 could not give at all: GPU-side frame time — the ~30 ms of Remastered-look
  card work and the ~58 ms of ray-traced card work stay whatever the shaders and the card
  make them (`inferred`, but it is what "bound by the card" means).

## 5. What a port would take

Through `render/gfx_metal.mm` (2,408 lines, read-only), part by part, with the Metal 4
counterpart from the headers. ("Untested" = read in the headers, not run.)

| part (lines) | what it is | Metal 4 counterpart |
|---|---|---|
| device, queue, frames — `Init` 2261-2305, `BeginFrame` 2027-2072, `EndFrame` 2183-2259, `Frame`/`Readback`/`ExtraWindow` 476-525, `ApplyLimit`/`WaitForNextFrame` 2005-2025 | classic queue, 3 frame slots via semaphore + `waitUntilCompleted`/`addCompletedHandler`, one classic command buffer per frame | `newMTL4CommandQueue`, allocator(s) per frame, `begin/endCommandBuffer`, `commit:count:options:`; completion through the feedback handler or a shared event — `waitUntilCompleted` and `status` are gone (`read`), so `Readback::Take` (490-494) and the frame's completed-handler bookkeeping (2243-2251) need reworking (`inferred` from the spike's feedback loop, which ran) |
| resources — buffers, textures, samplers: 963-1157, targets 1158-1195, defaults 1196-1262, blit copies 1044, 1130 | classic `MTLBuffer`/`MTLTexture`/`MTLSamplerState`, upload pages, blit encoder for copies and mipmaps | unchanged classic objects (`run`: the spike created and used them as-is); blit operations move onto the MTL4 compute encoder — `copyFromTexture:...toBuffer:`, `copyFromBuffer:`, `fillBuffer:`, `generateMipmapsForTexture:` (`read`: header; `run`: the texture→buffer readback copy) |
| pipelines — `BuildPipe` 866-939, `BlendState` 378-401, `Pipe` 403-431, specialization 109-223 and variants map | classic `newRenderPipelineStateWithDescriptor:` from reflected functions; per-feature specialized variants | `MTL4Compiler` + `MTL4RenderPipelineDescriptor`/`MTL4ComputePipelineDescriptor` with `MTL4LibraryFunctionDescriptor{name, library}` (`run`); `MTLVertexDescriptor` and depth-stencil state stay classic and are accepted (`read`: types unchanged; `run`: depth-stencil not exercised). Unspecialized pipelines + `newRenderPipelineStateBySpecialization` + `MTL4BlendStateUnspecialized` map naturally onto the engine's per-variant pipelines (`read`: header; untested) |
| bindings — `Bindings` 527-533, `BindBuffers` 1388-1412, `BindImages` 1414-1457, `DrawRecorder::Bind` 1541-1570, `Dispatch` 1459-1489 | per-encoder `setBuffers/setVertexBuffers/setFragmentBuffers/setTexture/setVertexTexture/setSamplerState/setBytes/setAccelerationStructure`, dirty flags | the only setter is `setArgumentTable[:atStages:]` (`read`); the dirty flags would write into one `MTL4ArgumentTable` and the draws snapshot it (`run`: table bound once, used by two render passes and a dispatch). The `setBytes` sizes array (slot 29) and the vertex stream (slot 30) become upload-page slices bound by `setAddress:` (`inferred`; the bytes call has no MTL4 equivalent). Vertex attribute strides can ride the table (`setAddress:attributeStride:atIndex:`, `supportAttributeStrides` — `read`, untested); index buffers stay draw-call parameters (`read`: `drawIndexedPrimitives:...indexBuffer:...`) |
| residency — `useResources:` calls in `BindImages` 1427, 1435 | per-encoder `useResources` for BLAS references | no `useResources` in any `MTL4*.h` (`read`); residency sets on the command buffer and queue instead (`read`: `useResidencySet` on the buffer, `addResidencySet` on the queue), untested |
| encoders and passes — `BeginPass` 1300-1339, `Pause`/`EndPass`/`Resume` 1263-1299, `Resolve` 1341-1360, `CopyTexture` 1362-1381, draws 1572-1628, parallel 1630-1662 | classic render pass descriptor, pass pause/resume by re-encoding, MSAA resolve, parallel encoders (off by default because of TBDR hangs, 640-646) | `MTL4RenderPassDescriptor` (`run`); the pause/interrupt pattern maps to Metal 4's suspending/resuming render encoders (`MTL4RenderEncoderOptionSuspending/Resuming` — `read`, untested); resolve stays a render-pass store action (`read`); draws: same names, same signatures (`run`: `drawPrimitives`) |
| ray tracing — `CreateGeometry` 1664-1736, `BuildAS` 1738-1761, `MakeScene` 1762-1836, `SetScene` 1832 | classic BLAS/TLAS descriptors, builds in dedicated command buffers, bound per stage at buffer slot 6 + `useResources` | descriptors have MTL4 twins (`MTL4AccelerationStructure.h`: geometry, primitive, instance — with motion and primitive-data options); builds run on the MTL4 compute encoder (`read`: `buildAccelerationStructure:` at `MTL4ComputeCommandEncoder.h:686`); the AS object type stays classic. Binding: no `setAccelerationStructure` exists on any MTL4 encoder (`read`: grep) — presumably a table slot like other resources, but I did not find or test the call. This is the one open hole |
| frame marks and timestamps — `Mark` 2105-2182, `Timestamp` 2074-2089, profiler 720-726, 2091-2103 | classic `MTLCounterSampleBuffer` timestamps at pass boundaries via a small blit | `MTL4CounterHeap` + `writeTimestampIntoHeap` on the command buffer and `writeTimestampWithGranularity:afterStage:intoHeap:` on the encoders (`read`: `MTL4CommandBuffer.h:174`, `MTL4RenderCommandEncoder.h:648`); the resolve-to-buffer step has an MTL4 form too (`read`; untested) |
| shader translation and cache — `Translate` 244-323, `Library` 325-339, `CompileMSL` 341-376, `ShaderKey` 233-242 | DXC → SPIRV-Cross (MSL 3.1) → classic library compile, MSL text cached on disk under `fa-metal-3.1/5` | keep the output (section 3); compile through `MTL4Compiler` (`run`); new cache key; the on-disk MSL cache carries over unchanged (`inferred`); archives become an optional second layer (`read`, untested) |
| presenting and windows — `ExtraWindow` 503-525, `MakePresenter` 1838, `Show` 1965-1998, `EndFrame`'s `Show(back_, [layer_ nextDrawable])` 2211 | `CAMetalLayer` drawables, a presenter pipeline, `signalDrawable` via the queue implicitly | `CAMetalLayer` stays; `MTL4CommandQueue` has `signalDrawable:`/`waitForDrawable:` (`read`: header) — explicit, and untested here because the spike had no window |
| readback and capture — `Readback` 486-500, capture blit 1989, `TakeCapture` 1999 | blit encoder `copyFromTexture` into a shared buffer + `waitUntilCompleted` + `status` | the copy runs on the compute encoder (`run`); the wait moves to the feedback handler or a shared event (`run` in the spike) |

Size, in the backend's own units. Of the 2,408 lines, the binding core (~90), the pipeline
build (~75), the frame bookkeeping and readback (~150), the shader compile path (~50) and the
timestamp/marks machinery (~90) are rewritten or substantially reworked; the encoder, pass,
draw-call, resource-creation and window code largely carries over with type renames; and the
argument-table, residency and allocator plumbing is new, on the order of a few hundred lines.
An honest order: roughly 500–900 lines changed and 200–500 added — call it a third to a half
of the file's size touched, not a date. The uncertainty is concentrated in ray-tracing binding
and in how much of the pause/resume pattern the suspending encoders absorb.

## 6. An order of work if it is ever done

A second backend `render/gfx_metal4.mm` on the same `render::gfx::Device` interface, so the
game can run both (`inferred` shape; the interface is `read`: `render/gfx.h`). At each step
the picture is compared with the Metal 3.1 backend and with Vulkan — the device interface's
capture path (`TakeCapture`/`CapturesLater`, `read`) gives the pixels, and the repository's
habit of picture-driving checks (`ui/tests/`, 180 scripts, e.g. `screens.lua`) gives the
harness (`read`: the folder; I did not read what each check asserts).

1. Device, allocator, queue, one frame, clear color to a target, present off. Proof: a capture
   is a solid clear, both backends agree.
2. Resources and a clear first: buffers, textures, upload pages, the argument table filled
   from the `Bindings` state, one textured triangle. Proof: pixel comparison against the Metal
   3.1 backend on a fixed scene.
3. The scene's passes: full `DrawRecorder`, vertex stream and index buffers through table slot
   30 and draw parameters, depth, MSAA resolve, the pause/resume pattern on suspending
   encoders. Proof: the checks above on a short game's replay, pictures compared against both
   backends.
4. Compute: dispatches, storage images, the blit operations on the compute encoder.
5. Ray tracing: descriptors in their MTL4 form, builds on the compute encoder, the scene
   bound through the table — with the open binding question (section 5) answered first.
6. The compile-hitch experiment: one look-switch pipeline set built with an archive, the
   hitch measured again, before any promise is believed.
7. Timestamps and the profiler last; they are diagnostics.

## 7. What this document does not know

- How an acceleration structure binds on Metal 4 (no setter found on the encoders; not
  tested) — the port's one real unknown.
- Vertex attribute streams and `[[stage_in]]` through an argument table (`read` only; the
  spike's vertices came from `vertex_id`).
- Residency sets in practice, archives and pipeline specialization behavior, suspending
  render encoders — all `read`, none `run`.
- Anything about presenting (no window was opened, by the rules of this spike).
- Whether Metal 4 changes GPU-side performance at all: nothing here ran the game; every
  performance claim rests on the measurements of 20 December 2026 plus the API reading.
- Whether the engine's largest translated shaders (the specialized variants, the
  depth/uint-slot fixups) compile cleanly through the MTL4 compiler: only small probes were
  fed through it.
- The caps beyond the argument table's (31/128/16): draws per command buffer, tables per
  encoder, allocators per queue — not in the headers I read, not probed.
- Intel Macs: macOS 26 is Metal 4's minimum, but whether an Intel Mac's GPU reports Metal 4
  support was not checked anywhere here.
- MoltenVK and the Vulkan backend are untouched by all of this; whether Metal 4 argues for or
  against the Vulkan path is a decision the numbers in section 4 inform, not one they make.
