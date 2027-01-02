if (testing) test_step();
if (!testing && clip != "") clip_run();
else if (!testing && global.stage_page != undefined) stage_draw();
else if (variable_global_exists("demo") && is_struct(global.demo)) demo_draw();
else draw_clear(#2b3038);
if (!testing && clip == "" && !global.demo.shots) stage_draw_buttons();
