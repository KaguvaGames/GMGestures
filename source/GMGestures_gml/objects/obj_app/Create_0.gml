// The self-test, or the demo.
if (os_browser == browser_not_a_browser) exception_unhandled_handler(function(e) {
    // write it down and stop, instead of a window that waits for somebody
    var f = file_text_open_append("gmgestures_log.txt");
    file_text_write_string(f, "RESULT=FAIL " + e.longMessage);
    file_text_writeln(f);
    file_text_close(f);
    show_debug_message("[gmgestures] RESULT=FAIL " + e.longMessage);
    return 1;
});
testing = demo_switch("autotest");
stage_go("duel");
clip = os_browser == browser_not_a_browser ? environment_get_variable("GMGESTURES_CLIP") : "";     // a clip made unattended: scr_stage
if (testing) test_begin();
else if (clip != "") {
    demo_begin(false);
    clip_begin(clip);
} else {
    var shots = demo_switch("show");
    demo_begin(shots, !shots);
}
