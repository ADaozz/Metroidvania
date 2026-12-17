extends Resource
## Optional ordinary ground locomotion only. Denominated in world pixels
## and fixed physics ticks. These values never consult an animation key.
@export_range(60.,480.,1.) var run_px_s:float=312.
@export_range(40.,260.,1.) var walk_px_s:float=144.
@export_range(480.,6000.,60.) var approach_px_s2:float=2808.
@export_range(.12,.70,.01) var run_hip_sway:float=.26
@export_range(.86,1.10,.01) var run_stride_metric:float=1.
@export_range(.38,.54,.01) var walk_stride_metric:float=.46
