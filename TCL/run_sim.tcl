# elab.tcl 에서 만든 $rtl 사용

close_project -quiet
create_project sim_prj build/sim_prj -part xc7z020clg400-1 -force
add_files $rtl
add_files -fileset sim_1 [glob TB/*.sv]
set_property -name xsim.simulate.runtime -value all -objects [get_filesets sim_1]

set_property top tb_tick_gen [get_filesets sim_1]
launch_simulation
close_sim

set_property top tb_btn_sync [get_filesets sim_1]
launch_simulation
close_sim

set_property top tb_cfg_sync [get_filesets sim_1]
launch_simulation
close_sim

set_property top tb_input_stage [get_filesets sim_1]
launch_simulation
close_sim

set_property top tb_fsm [get_filesets sim_1]
launch_simulation
close_sim

set_property top tb_paddle [get_filesets sim_1]
launch_simulation
close_sim

set_property top tb_ball [get_filesets sim_1]
launch_simulation
close_sim

set_property top tb_collision [get_filesets sim_1]
launch_simulation
close_sim

set_property top tb_score [get_filesets sim_1]
launch_simulation
close_sim

set_property top tb_game_engine [get_filesets sim_1]
launch_simulation
close_sim

set_property top tb_status_out [get_filesets sim_1]
launch_simulation
close_sim

set_property top tb_game [get_filesets sim_1]
launch_simulation
close_sim

set_property top tb_axi_lite [get_filesets sim_1]
launch_simulation
close_sim

set_property top tb_pong_ip [get_filesets sim_1]
launch_simulation
close_sim

