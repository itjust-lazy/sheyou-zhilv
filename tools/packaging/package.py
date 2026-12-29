"""Build the per-user x64 installer after export.py. Requires Python 3.12 and pywin32."""
from pathlib import Path
import gc, os, shutil, uuid, warnings
warnings.filterwarnings('ignore', category=DeprecationWarning)
import msilib as m
from msilib import schema, sequence
import win32com.client

root=Path(__file__).resolve().parents[2]
os.chdir(Path(__file__).resolve().parent/'.build')
assert m.AMD64
name='301格斗'
version='1.1.0'
label=name+'v'+version
out=root/'发行版'/(label+'.msi')
out.parent.mkdir(exist_ok=True)
product='{F13AD3A8-4696-4516-A9AB-5DE64B0F8F61}'
upgrade='{A6B41C4E-900A-4530-9D77-9722393ED0B2}'
def guid(key):
    return '{'+str(uuid.uuid5(uuid.UUID(upgrade.strip('{}')),key)).upper()+'}'

temp=Path('Dorm301.msi')
db=m.init_database(str(temp),schema,'Dorm301',product,version,'Dorm301')
db.Close()
def set_codepage():
    Path('lang.idt').write_bytes(b'\r\n\r\n936\t_ForceCodepage\r\n')
    engine=win32com.client.Dispatch('WindowsInstaller.Installer')
    database=engine.OpenDatabase(str(temp.resolve()),1)
    database.Import(str(Path.cwd()),'lang.idt')
    database.Commit()
set_codepage()
gc.collect()
db=m.OpenDatabase(str(temp),m.MSIDBOPEN_TRANSACT)
def rows(table,*items):
    m.add_data(db,table,items)
def update(key,value):
    view=db.OpenView("UPDATE Property SET Value=? WHERE Property='"+key+"'")
    rec=m.CreateRecord(1)
    rec.SetString(1,value)
    view.Execute(rec)
    view.Close()

update('Manufacturer',name)
update('ProductName',label)
update('ProductLanguage','2052')
si=db.GetSummaryInformation(15)
for pid,value in [(m.PID_CODEPAGE,936),(m.PID_TEMPLATE,'x64;2052'),(m.PID_PAGECOUNT,500),
                  (m.PID_WORDCOUNT,10),(m.PID_TITLE,'Windows Installer'),
                  (m.PID_SUBJECT,label),(m.PID_AUTHOR,name),(m.PID_APPNAME,'Windows Installer')]:
    si.SetProperty(pid,value)
si.Persist()
del si
rows("Property",("UpgradeCode",upgrade),("DefaultUIFont","BaseFont"),
     ("INSTALLLEVEL","1"),("DESKTOPICON","1"),("ARPNOMODIFY","1"),
     ("ARPPRODUCTICON","Dorm301.ico"),("ARPNOREPAIR","1"))
rows("LaunchCondition",("VersionNT64","请使用 64 位 Windows 安装本游戏。"))
rows("Directory",("TARGETDIR",None,"SourceDir"),("LocalAppDataFolder","TARGETDIR","."),
     ("Programs","LocalAppDataFolder","Programs"),("INSTALLDIR","Programs","Dorm301"),
     ("ProgramMenuFolder","TARGETDIR","."),("DesktopFolder","TARGETDIR","."))
rows("Feature",("Game",None,label,None,1,1,"INSTALLDIR",0))
rows("Icon",("Dorm301.ico",m.Binary("Dorm301.ico")))
rows("Binary",("DormIcon",m.Binary("Dorm301.ico")))
cab=m.CAB("Dorm301.cab")
for key,filename in [("GameExe","GAME.EXE|301格斗.exe"),("Data","GAME.PCK|301格斗.pck"),("Notices","Notices.txt")]:
    path=Path(filename.split('|')[-1])
    assert path.is_file()
    seq,_=cab.append(str(path),str(path),key)
    rows('File',(key,"Core",filename,path.stat().st_size,None,None,512,seq))
cab.commit(db)
for component,folder,condition in [('Core','INSTALLDIR',None),('Menu','ProgramMenuFolder',None),('Desktop','DesktopFolder','DESKTOPICON')]:
    rows("Component",(component,guid(component),folder,260,condition,"Key"+component))
    rows("FeatureComponents",("Game",component))
    rows("Registry",("Key"+component,1,r"Software\Dorm301\Game",component,"[INSTALLDIR]" if component=='Core' else "1",component))
    if component!='Core':
        rows("Shortcut",(component+"Link",folder,"GAME301|"+label,component,"[#GameExe]",None,label,None,"Dorm301.ico",0,1,"INSTALLDIR"))
# Restore the actual installation folder on later maintenance/uninstall runs.
rows("RegLocator",("SavedGamePath",1,r"Software\Dorm301\Game","Core",18))
rows("AppSearch",("INSTALLDIR","SavedGamePath"))
rows("RemoveFile",("RemoveGameFolder","Core",None,"INSTALLDIR",2))

for table in ('InstallExecuteSequence','AdminExecuteSequence','AdvtExecuteSequence'):
    actions=getattr(sequence,table)
    if table=='InstallExecuteSequence':
        actions=[(k,'Installed' if k=='AppSearch' else cond,n) for k,cond,n in actions]
    rows(table,*actions)
cost=[("CostInitialize",None,800),("FileCost",None,900),("CostFinalize",None,1000)]
rows("AdminUISequence",*cost,("ExecuteAction",None,1300))
rows("InstallUISequence",("LaunchConditions",None,100),("AppSearch","Installed",400),*cost,("Welcome","NOT Installed",1100),
     ("Maintenance","Installed AND NOT REMOVE AND NOT REINSTALL",1110),
     ("Progress",None,1250),("ExecuteAction",None,1300),
     ("Finished","NOT REMOVE",-1),("Failed",None,-3))
rows("TextStyle",("BaseFont","Microsoft YaHei UI",9,0x362629,0),
     ("Heading","Microsoft YaHei UI",14,0x704d20,1),
     ("Secondary","Microsoft YaHei UI",9,0x635756,0))
rows("CheckBox",("DESKTOPICON","1"))

def dialog(key,heading,cancel='Cancel'):
    dlg=m.Dialog(db,key,50,50,350,192,3,label,'OK','OK',cancel)
    dlg.control('Face','Icon',15,12,32,32,1,None,'DormIcon',None,None)
    dlg.text('Heading',56,15,277,25,3,'{\\Heading}'+heading)
    dlg.line('Top',12,49,326,1)
    dlg.line('End',12,151,326,1)
    return dlg
def button(dlg,key,x,title,next_key,action):
    dlg.pushbutton(key,x,161,72,21,3,title,next_key).event('EndDialog',action)

dlg=dialog('Welcome','安装 '+label)
dlg.text('Desc',19,61,313,18,3,'仅为当前用户安装，约需 95 MB 空间。')
dlg.text('Path',19,81,313,25,3,'{\\Secondary}[INSTALLDIR]')
dlg.checkbox('Desktop',19,115,260,18,3,'DESKTOPICON','创建桌面快捷方式','OK')
button(dlg,'OK',182,'安装','Cancel','Return')
button(dlg,'Cancel',262,'取消','Desktop','Exit')
dlg=dialog('Maintenance',label+' 已安装')
dlg.text('Desc',19,66,313,50,3,'要卸载游戏吗？卸载会移除游戏文件和快捷方式，并保留个人存档。')
uninstall=dlg.pushbutton("OK",182,161,72,21,3,"卸载","Cancel")
uninstall.event('Remove','ALL','1',1)
uninstall.event('EndDialog','Return','1',2)
button(dlg,"Cancel",262,"取消","OK","Exit")

dlg=m.Dialog(db,'Progress',50,50,350,106,1,label,'Title',None,None)
dlg.text('Title',18,16,310,23,3,'{\\Heading}正在处理游戏文件')
dlg.control('Bar','ProgressBar',18,63,314,12,1,None,None,None,None)
rows('EventMapping',('Progress','Bar','SetProgress','Progress'))

dlg=dialog('Finished','安装完成','OK')
dlg.text('Result',20,66,311,63,3,'可从开始菜单打开「'+label+'」。游戏存档单独保存在当前用户目录中。')
button(dlg,'OK',262,'完成','OK','Return')
dlg=dialog('Failed','操作未完成','OK')
dlg.text('Result',20,66,311,63,3,'请关闭正在运行的游戏，确认磁盘空间充足后重试。')
button(dlg,'OK',262,'关闭','OK','Return')
db.Commit()
db.Close()
gc.collect()
db=m.OpenDatabase(str(temp),m.MSIDBOPEN_READONLY)
view=db.OpenView("SELECT Value FROM Property WHERE Property='ProductName'")
view.Execute(None)
assert view.Fetch().GetString(1)==label
view.Close()
db.Close()
shutil.copyfile(temp,out)
print(out,out.stat().st_size)
