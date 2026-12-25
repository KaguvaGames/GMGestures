// -shots: the picture for the README (a star drawn from the recordings casts the meteor), then quit
if (testing || !global.demo.shots) exit;
shot_step++;
if (shot_step == 150) surface_save(application_surface, "gmgestures_shot_cast.png");
if (shot_step == 160) game_end();
