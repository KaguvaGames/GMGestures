if (testing) test_step();
if (variable_global_exists("demo") && is_struct(global.demo)) demo_draw();
else draw_clear(#2b3038);
