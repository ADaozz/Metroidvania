extends RefCounted
## Separate emitters: glass body, scattered chromatic irradiance and a
## blue-grey sky seen through the actual collapsed western arcade. Neither
## albedo nor the stained-glass picture is projected on the wet floor.
var diffuser:PackedColorArray=PackedColorArray()
var portal:PackedFloat32Array=PackedFloat32Array()
var archive:Dictionary={}
var drift:=.204

func setup(lib) -> void:
    if DisplayServer.get_name().to_lower()=="headless":return
    var pane:Image=lib.bundle("b01_arch_glass_01").maps.emissive.get_image()
    var stone:Image=lib.bundle("b01_arch_ring").maps.albedo.get_image()
    if pane==null or stone==null:
        push_error("Missing registered aperture")
        return
    if stone.is_compressed():stone.decompress()
    if pane.is_compressed():pane.decompress()
    # Windblown low clouds: integrate the hemisphere, NOT the icon.
    # A coarse angular basis retains muted colour lobes but not a picture.
    var profile:=PackedColorArray()
    for x in pane.get_width():
        var integral:=Color(0.,0.,0.,0.)
        var mass:=0.
        for y in range(34,pane.get_height()-8,3):
            var c:=pane.get_pixel(x,y)
            if c.a>.98:integral+=c
            mass+=1.
        profile.append(integral/mass)
    for x in profile.size():
        var diffuse:=Color(0.,0.,0.,0.)
        var total:=0.
        for offset in range(-49,50,3):
            var k:=exp(-.5*pow(float(offset)/18.3,2))
            diffuse+=profile[clampi(x+offset,0,profile.size()-1)]*k
            total+=k
        diffuser.append(diffuse/total)
    # Sample the open space *under* the cusps. Screen texels above the
    # outer arch are also transparent, but do not represent an opening.
    var aperture:=PackedFloat32Array()
    for x in stone.get_width():
        var lit:=0.
        var count:=0.
        for y in range(107,248,3):
            var ix:=clampi(x+roundi((y-169)*drift),0,stone.get_width()-1)
            var open:=1.-stone.get_pixel(ix,y).a
            var admitted:=smoothstep(57.,119.,float(ix))*(1.-smoothstep(338.,389.,float(ix)))
            lit+=open*admitted
            count+=1.
        aperture.append(lit/count)
    for x in aperture.size():
        var weighted:=0.
        var sum:=0.
        for off in range(-12,13):
            var w:=exp(-.5*pow(float(off)/4.8,2.))
            weighted+=aperture[clampi(x+off,0,aperture.size()-1)]*w
            sum+=w
        portal.append(weighted/sum)
    print("KNELL_DIFFUSER pane=",diffuser.size()," aperture=",portal.size()," sun=0 cloud_cover=0.94")

func transmission() -> Texture2D:
    if portal.is_empty():return null
    var cols:=portal.size()
    var field:=Image.create(cols,12,false,Image.FORMAT_RGBA8)
    for y in 12:
        var sigma:=2.3+float(y)*.95
        for x in cols:
            var weighted:=0.
            var mass:=0.
            for off in range(-25,26,2):
                var w:=exp(-.5*pow(float(off)/sigma,2))
                weighted+=portal[clampi(x+off,0,cols-1)]*w
                mass+=w
            var clear:=weighted/mass
            field.set_pixel(x,y,Color(clear,clear,clear,1.))
    return ImageTexture.create_from_image(field)

func skylight(at:Vector2,extent:float) -> Texture2D:
    if portal.is_empty():return null
    var side:=128
    var field:=Image.create(side,side,false,Image.FORMAT_RGBA8)
    for y in side:
        var fy:=(float(y)+.5)/float(side)*2.-1.
        var wy:float=at.y+fy*extent
        for x in side:
            var fx:=(float(x)+.5)/float(side)*2.-1.
            var wx:float=at.x+fx*extent
            var from_x:=wx-20.-(wy-111.)*drift
            var col:=clampi(roundi(from_x),0,portal.size()-1)
            var skylobe:=portal[col]*portal[col]
            var through:=(1.-smoothstep(389.,442.,wx))
            var radius:=Vector2(fx,fy).length()
            var sky:=(1.-smoothstep(.22,1.,radius))*(.32+.68*skylobe*through)
            field.set_pixel(x,y,Color(sky,sky,sky,1.))
    return ImageTexture.create_from_image(field)

func cookie(at:Vector2,extent:float,z:float) -> Texture2D:
    if diffuser.is_empty():return null
    if archive.has(z):return archive[z]
    var side:=112
    var field:=Image.create(side,side,false,Image.FORMAT_RGBA8)
    var w:=diffuser.size()
    for y in side:
        var fy:=(float(y)+.5)/float(side)*2.-1.
        var wy:float=at.y+fy*extent
        var drop:=maxf(0.,wy-165.)
        var axis:=974.-drop*.123+(z-.11)*15.
        var width:=179.+drop*.232
        for x in side:
            var fx:=(float(x)+.5)/float(side)*2.-1.
            var wx:float=at.x+fx*extent
            var u:float=.5+.5*(wx-axis)/width
            var edge:=smoothstep(-.13,.30,u)*(1.-smoothstep(.7,1.13,u))
            var falloff:=1.-smoothstep(.22,1.,Vector2(fx,fy).length())
            var source:=diffuser[clampi(roundi(u*(w-1)),0,w-1)]
            var tint:=Color(.62,.62,.68)
            tint.r+=minf(.35,source.r*1.92)
            tint.g+=minf(.25,source.g*1.54)
            tint.b+=minf(.19,source.b*1.80)
            var energy:=edge*falloff*(.28+.72*source.a)*smoothstep(87.,331.,wy)
            field.set_pixel(x,y,Color(tint.r*energy,tint.g*energy,tint.b*energy,1.))
    var texture:=ImageTexture.create_from_image(field)
    archive[z]=texture
    return texture
