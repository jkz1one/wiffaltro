# Godot Career lease bridge qualification (Linux only)

Run `sh run.sh /absolute/path/to/the/pinned-godot-editor`. The runner compiles
against the pinned editor's own GDExtension header, using the same native binding source as the Mac adapter. The test creates a new
private scratch project and loads the bridge explicitly in the runtime. No
native binary, generated interface, editor cache or save is checked in.

The owner calls the actual native lease core through Godot. It refuses the
wrong directory; its real `OS.execute_with_pipe` child verifies its immediate
parent owns the lease and cannot become an owner. The parent retains the
lease. This tests the same process-launch API used by the Career CPU and
archive readers. The separate C process test covers abnormal owner exit.

This is not a production integration. The bridge accepts only the test leaf
and uses no real profile. Editor filesystem discovery is out of scope for
this fixture; the initial clean editor import aborted while explicit runtime
loading passed. A production package must separately verify its build and
controlled runtime load, fixed native Mac profile, worker roles, and actual
save/reopen.
