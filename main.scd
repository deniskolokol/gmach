// A sketch for a soundtrack project for a non-existent movie based on the book
// "Pamiętnik znaleziony w wannie" ("Memoirs Found in a Bathtub") by
// Stanisław Lem.

// Quit the server before starting the whole thing.
s.quit;

// Record:
s.record(bus: 8, numChannels: 3);
s.stopRecording;


(
// Server config.
Server.default = s = Server.local;

// Behringer U-Foria: 2
// Focusrite Saffire: 4
// PreSonus Studio: 18
s.options.numInputBusChannels = 18;

// Behringer U-Foria: 2
// Focusrite Saffire: 10
// PreSonus Studio: 18
s.options.numOutputBusChannels = 18;

s.options.blockSize = 512;
s.options.memSize = 2097152; // 2Gb
s.options.numBuffers = 2048;

s.newBusAllocators;
ServerBoot.removeAll;
ServerTree.removeAll;
ServerQuit.removeAll;

// Global variables.
~out = 0;

// Project parent path.
~projectPath = PathName(thisProcess.nowExecutingPath).parentPath;


// Accent pattern generator.
~fillAccents = { |beats, clicks, accentOn|
    // the param `accentOn` can be either:
    // - an Integer indicating which click to accent (1-based index),
    //   e.g. 1 for the first click, 2 for the second click, etc.
    // - an Array of click indices to accent, e.g. [1, 3] for accents on the
    //   first and third clicks.
    //
    // Returns an Array of 0s and 1s, where 1 indicates an accented click.
    // Examples:
    // - for 4 clicks per beat, accent on the first click: [1, 0, 0, 0]
    // - for 4 clicks per beat, accent on the third click: [0, 0, 1, 0]
    // Irregular accent patterns can be created by setting accentOn to an Array
    // of click indices to accent, e.g. [1, 3] for accents on the first and
    // third clicks - in this case the resulting pattern would be [1, 0, 1, 0]
    // for 4 clicks per beat.
    //
    // Warning: invalid values (such as negative integers or values that exceed
    // the number of clicks per beat) will result in no accents being applied.
    var accents;
    case 
    { accentOn.isInteger and: { accentOn > 0 } } {
        accents = Array.fill(beats, { |i|
            Array.fill(clicks, { |j| if (accentOn == (j+1)) { 1 } { 0 }})
        });
    }
    { accentOn.isArray } {
        accents = Array.fill(beats, { |i|
            Array.fill(clicks, { |j| if (accentOn.includes(j+1)) { 1 } { 0 }})
        });
    }
ł    { "Invalid accentOn value. Must be a positive Integer or an Array of click indices.".postln; 
      accents = Array.fill(beats, { |i| Array.fill(clicks, 0) }) // Default to no accents
    };
};


// Global functions.
~makeBuffers = {
    "> Loading buffers...".post;
    ~buffers = Dictionary.new;
    PathName(~projectPath +/+ 'samples').entries.do {
        arg subfolder;
        ~buffers.add(
            subfolder.folderName.asSymbol -> Array.fill(
                subfolder.entries.size,
                { |i| Buffer.read(s, subfolder.entries[i].fullPath) };
            )
        )
    };
    postf("OK\n");
};

~makeBuses = {
    "> Creating buses...".post;
    ~bus = Dictionary.new;
    ~bus.add(\reverb -> Bus.audio(s, 2));
    postf("OK\n");
};

~makeNodes = {
    "> Initiating configuration of groups and synths...".post;
    s.bind({
        ~mainGrp = Group.new;
        ~reverbGrp = Group.after(~mainGrp);
        ~reverbSynth = Synth.new(
            \reverb, [
                \amp, 1,
                \predelay, 0.1,
                \revtime, 1.8,
                \lpf, 4500,
                \mix, 0.35,
                \in, ~bus[\reverb],
                \out, ~out
            ],
            ~reverbGrp
        )
    });
    postf("OK\n");
};

~makeEvents = {

    // Tempo.
    ~bpm = 90;
    ~scheduler = TempoClock.new(~bpm/60).schedAbs(0, { ~scheduler.beatsPerBar_(4) });
    ~dur = 1/4;

    "> Preparing patterns...".post;
    ~patts = Dictionary.new;
    ~patts[\hi_hat]= Pbind(
        \instrument, \bufplay,
        \dur, Pseq(~dur / 2 ! 16, inf),
        \buf, Pfunc({ ~hihat }),
        \amp, Pseq(
            // first beat is an accent
            ([1, \, Pwhite(0.85, 1.0, 1), \, 1, \, Pwhite(0.85, 1.0, 1), \] ! 2).flatten,
            inf
        ),
        \pan, 0.3,
        \outRec, Pfunc({ ~outRecHihat }),
    );
    ~patts[\open_hat]= Pbind(
        \instrument, \bufplay,
        \dur, Pseq(~dur ! 8, inf),
        \buf, Pfunc({ ~ohat }),
        \amp, Pseq([1, \, Pwhite(0.85, 1.0, 1), \, 1, \, Pwhite(0.85, 1.0, 1), \], inf), // first beat is an accent
        \pan, 0.3,
        \outRec, Pfunc({ ~outRecHihat }),
    );
    ~patts[\open_hat_support] = Pbind(
        \instrument, \bufplay,
        \dur, Pseq(~dur ! 8, inf),
        \buf, Pfunc({ ~hihat }),
        \amp, Pseq([Pwhite(0.85, 1.0, 1), \, \, \, Pwhite(0.85, 1.0, 1), \, \, \], inf),
        \pan, 0.3,
        \outRec, Pfunc({ ~outRecHihat }),
    );
    ~patts[\sliding_hat_support] = Pbind(
        \instrument, \bufplay,
        \dur, Pseq(~dur ! 8, inf),
        \buf, Pfunc({ [~sli_hi_hat1, ~sli_hi_hat2, ~sli_hi_hat3].choose }),
        \amp, Pseq([
            Pseq([\, \, \, \, \, \, \, Pxrand([0, Pwhite(0.2, 0.8, 1)], 1)], 1),
            Pseq([\, \, \, \, \, \, \, 1], 1),
        ], inf),
        \pan, 0.3,
        \outRec, Pfunc({ ~outRecHihat }),
    );
    ~patts[\kick] = Pbind(
        \instrument, \bufplay,
        \dur, Pseq(~dur ! 8, inf),
        \buf, Pfunc({ ~kick }),
        // kick is too loud, so we set its amplitude to 0.8 and leave some
        // headroom for reverb and other effects.
        \amp, Pseq(#[0.8, \, \, \, 0.8, \, \, \], inf),
        \outRec, Pfunc({ ~outRecKick }),
    );

    ~patts[\snare_sparse] = Pbind(
        \instrument, \bufplay,
        \dur, Pseq(~dur ! 8, inf),
        \buf, Pfunc({ ~snare }),
        \amp, Pseq([
            Pseq(    #[ \,   \,   1,   \,   \,   \,   1,  \  ], 3), // fig 1 - main line
            Pxrand([
                Pseq(#[ \,   \,   1,   \,   \,   \,   1,  \ ], 1), // fig 2 - drum fill 1
                Pseq(#[ \,   1,   \,   1,   \,   \,   1,  \ ], 1), // fig 3 - drum fill 2
                Pseq(#[ \, 0.4,   1, 0.2,   \,   \, 0.2,  1 ], 1), // fig 4 - drum fill 3
                Pseq(#[ \, 0.8,   1,   \, 0.6, 0.8, 0.2,  1 ], 1), // fig 5 - drum fill 4
            ], 1)
        ], inf),
        \pan, -0.3,
        \outRec, Pfunc({ ~outRecSnare }),
    );

    ~patts[\snare_dense] = Pbind(
        \instrument, \bufplay,
        \dur, Pseq(~dur ! 8, inf),
        \buf, Pseq([
            Pfuncn({ ~snare }, 24),
            Pfuncn({ ~snare_brush_hard }, 8),
        ], inf),
        \amp, Pseq([
            Pseq(    #[ \,   \,   1,   \,   \,   \,   1,  \  ], 3), // fig 1 - main line
            Pxrand([
                Pseq(#[  \,   \,   1,   \,   \,   \,   1, 0.5 ], 1), // fig 2 - drum fill 1
                Pseq(#[  \,   1,   \,   1,   \,   \,   1, 0.5 ], 1), // fig 3 - drum fill 2
                Pseq(#[  1, 0.2,   1, 0.2,   \,   \, 0.2,   1 ], 1), // fig 4 - drum fill 3
                Pseq(#[  0.6, 0.8, 1,    \, 0.6, 0.8, 0.2,  1 ], 1), // fig 5 - drum fill 4
            ], 1)
        ], inf),
        \pan, -0.3,
        \outRec, Pfunc({ ~outRecSnare }),
    );
    ~patts[\snare_fill] = Pbind(
        \instrument, \bufplay,
        \dur, Pseq(~dur ! 8, inf),
        \buf, Pfunc({ ~snare }), 
        \amp, Pseq([
            // fig 1 - main line
            Pseq([\, \, \, \, \, \, \, \], 1),
            Pseq([\, \, \, \, \, \, \, \], 1),
            Pseq([\, \, \, \, \, \, \, Pwhite(0.33, 0.88, 1)], 1),
            Pseq([Pwrand([0, Pwhite(0.33, 0.66, 1)], [0.4, 0.6], 1), \, \, \, \, 1, \, 1], 1),
        ], inf),
        \pan, -0.3,
        \outRec, Pfunc({ ~outRecSnare }),
    );
    ~patts[\snare_brush_echo_fill] = Pbind(
        \instrument, \bufplay,
        \rate, Pwhite(0.88, 1.1, inf),
        \dur, Pseq(~dur ! 8, inf),
        \buf, Pfunc({ ~snare_brush_echo }), 
        \amp, Pseq([
            // fig 1 - main line
            Pseq([\, \, \, \, \, \, \, 1], 1),
            Pseq([\, \, \, \, \, \, \, \], 1),
            Pseq([\, \, \, \, \, \, \, Pwhite(0.33, 0.88, 1)], 1),
            Pseq([Pwrand([0, Pwhite(0.33, 0.66, 1)], [0.4, 0.6], 1), \, \, \, \, 1, \, 1], 1),
        ], inf),
        \pan, -0.3,
        \outRec, Pfunc({ ~outRecSnare }),
    );
    postf("OK\n");

    "> Loading event definitions...".post;
    ~evnts = List.new;

    ~evnts.add(Dictionary[
        \name -> \beat_base_hhat,
        \patt -> Pdef(
            \beat_base_hhat,
            Ptpar([
                0.0, ~patts[\hi_hat],
                0.0, ~patts[\open_hat_support],
                0.0, ~patts[\sliding_hat_support],
                0.0, ~patts[\kick],
                0.0, ~patts[\snare_sparse],
                0.0, ~patts[\snare_fill],
            ])
        )
    ]);

    ~evnts.add(Dictionary[
        \name -> \beat_hat,
        \patt -> Pdef(
            \beat_hat,
            Ptpar([
                0.0, ~patts[\open_hat],
                0.0, ~patts[\open_hat_support],
                0.0, ~patts[\sliding_hat_support],
            ])
        )
    ]);

    ~evnts.add(Dictionary[
        \name -> \beat_base_ohat,
        \patt -> Pdef(
            \beat_base_ohat,
            Ptpar([
                0.0, ~patts[\open_hat],
                0.0, ~patts[\open_hat_support],
                0.0, ~patts[\sliding_hat_support],
                0.0, ~patts[\kick],
                0.0, ~patts[\snare_dense],
                0.0, ~patts[\snare_brush_echo_fill],
            ])
        )
    ]);
    postf("OK\n");
};

~makeGUI = {
    var buttons = List.new;
    var palette = QPalette.system;

    ~win = Window.new("<new song>", Rect(0, 540, 807, 863), resizable: false);
    ~win.view.decorator = FlowLayout(~win.view.bounds, 5@5, 5@5);
    palette.setColor(Color(35, 36, 47), \window);
    ~win.view.palette = palette;

    ~evnts.do { |ev|
        buttons.add(
            Button(~win, 140@40)
            .states_([
                [ev[\name].asString, Color.white, Color.gray],
                [ev[\name].asString, Color.white, Color.red]
            ])
            .action_({ |bt|
                if (bt.value == 1) {
                    buttons.do { |btn|
                        if (btn != bt) {btn.valueAction_(0)}
                    };
                    ev[\patt].play(~scheduler, quant: Quant(4));
                } {
                    ev[\patt].stop;
                }
            })
        )
    };
    ~win.view.keyDownAction = { |view, char, modifiers, unicode, keycode|
        [view, char, modifiers, unicode, keycode].postln;
        case
        { keycode == 98 } { // [b]
            if (modifiers == 524288) { // Alt + b
                ~win.bounds.postln;
            }
        }
    };
    ~win.front;
};


// Load external file
~loadExternal = { |path, descr=nil, autoSync=false|
    postf("> Loading %... ", if(descr.notNil && {descr.notEmpty}) {descr} {path});
    if (this.executeFile(path).isNil.not) {
        "OK".postln;
        if (autoSync) {
            "[i] Server sync... ".post;
            s.sync; // wait until all asynchronous tasks are finished
            "OK".postln;
        };
    } {
        postf("ERROR: Could not load %!\n", path);
    };
};


~cleanup = {
    "[i] Cleaning up".postln;

    ~win.close;

    "> Resetting bus counter...".post;
    s.newBusAllocators;
    postf("OK\n");

    "> Freeing MIDI...".post;
    MIDIdef.freeAll;
    postf("OK\n");

    "> Removing all functions...".post;
    ServerBoot.removeAll;
    ServerTree.removeAll;
    ServerQuit.removeAll;
    postf("OK\n");
};


// Register functions with ServerBoot/-Quit/-Tree (which control
// presicely when these functions get evaluated).
ServerBoot.add(~makeBuffers);
ServerBoot.add(~makeBuses);
ServerQuit.add(~cleanup);


CmdPeriod.doOnce({
    "[!] Caught signal: <shut down>".postln;
    ~cleanup.();
    postf("OK\n\n");
});


// Boot server
s.waitForBoot({
    // wait until all asynchronous tasks are finished
    s.sync;

    // Load external files that does require server to be booted.
    ~loadExternal.(~projectPath +/+ "synthdef.scd", "synth definitions", autoSync:true);
    ~loadExternal.(~projectPath +/+ "patterns.scd", "event definitions", autoSync:true);

    // yes, again!
    s.sync;

    // Register remaining functions
    ServerTree.add(~makeNodes);
    ServerTree.add(~makeEvents);
    ServerTree.add(~makeGUI);

    // Re-initialize the Node Tree and cause ServerTree to re-evaluate those functions above:
    // - defines our event dictionary;
    // - enables MIDI functionality;
    // - creates out initial NodeTree with two grups and one synth.
    s.freeAll;

    // s.meter;
    // s.plotTree;

    // ...and again!
    s.sync;

    // This should be controlled by GUI or MIDI
    // ~evnts[\beat_base].value;
})
)


// WARNING:
// Adapt thge following code to this song (add more variations in arrpegio, document the Neutron patch)

// Initialize the MIDI Client
MIDIClient.init;

// Look at the list of MIDI Destinations in the Post window.
// You'll see something like:
// MIDI Endpoint("Your MIDI Interface Name", "Port Name")
MIDIClient.destinations.do(_.postln);

// Create the MIDIOut object.
// Replace the strings below with the exact names from your MIDI destination list.
// For example: ~synthMIDIOut = MIDIOut.newByName("Scarlett 2i2 MIDI", "Scarlett 2i2 MIDI Port");
~synthMIDIOut = MIDIOut.newByName("Neutron", "Neutron");

// Optional: Set latency to match your server for better sync
~synthMIDIOut.latency = Server.default.latency;

// MIDI pattern to send note events to the Neutron.
(
~bpm = 90;
~scheduler = TempoClock.new(~bpm/60).schedAbs(0, { ~scheduler.beatsPerBar_(4) });

p = Pbind(
    // --- MIDI Specific Keys ---
    \type, \midi,          // This is a MIDI event
    \midiout, ~synthMIDIOut, // Send it to your Neutron
    \midicmd, \noteOn,     // The command is a note (default)
    \chan, 0,              // MIDI Channel (0 is channel 1 for Neutron)

    // --- Musical Content ---
    \midinote, Pseq(
        [
            49, 55, 58,
            48, 55, 59,
        ] ++ ([Pwrand([37, 43, 46], [0.7, 0.2, 0.1]), Prand([37, 43])] ! 5).flatten,
    inf),

    // --- Performance Parameters ---
    \dur, 0.25, // Duration between notes (quarter notes)
    \legato, 0.5, // Note length (0.5 = staccato, 1 = full duration)
    \amp, Pwhite(0.8, 1, inf) // Velocity (MIDI velocity mapped from amp)
).play(~scheduler, quant: Quant(4))
)

p.stop;
