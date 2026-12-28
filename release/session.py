"""Make a wc3270 session file as its Session Wizard would (4.5ga6, version 5).

The Session Wizard is not in the package. wc3270 takes the font size only
from the block of hex that the wizard writes, with a checksum before it.
"""
import ctypes as C
S=C.c_char*256; D=C.c_uint32; B=C.c_ubyte
class Session(C.Structure):          # session_t in wc3270/relinkc.h
    _fields_=[(n,t) for n,t in [('session',S),('host',S),('port',D),('luname',S),('tls',D),
     ('proxy_type',S),('proxy_host',S),('proxy_port',S),('model',D),('codepage',S),('is_dbcs',D),
     ('wpr3287',D),('printerlu',S),('printer',S),('printercp',S),('keymaps',S),('flags',B),
     ('ov_rows',B),('ov_cols',B),('point_size',B),('flags2',B),('proxy_user',S),('proxy_password',S),
     ('accept_hostname',S),('font_name',S),('font_weight',D)]]
AUTO_SHORTCUT=2; NEW_VHC_DEFAULT=1
def session(size,model=3,font=b'Consolas'):
    s=Session(session=b'PICO-OS',host=b'localhost',port=3270,model=model,codepage=b'bracket',
              flags=AUTO_SHORTCUT,flags2=NEW_VHC_DEFAULT,point_size=size,font_name=font,font_weight=400)
    raw=bytes(s)
    t='''! wc3270 session 'PICO-OS', letters of size %d
! The settings of the PICO/OS terminal. Do not change the lines down to the
! one that begins with !* , or wc3270 cannot read them. For smaller or larger
! letters, double-click  terminal-size.bat  in the folder tools.
wc3270.hostname: localhost:3270
wc3270.model: %d
wc3270.codePage: bracket
wc3270.autoShortcut: True
wc3270.verifyHostCert: True
!
'''%(size,model)
    t+=''.join('!x'+raw[i:i+32].hex()+'\n' for i in range(0,len(raw),32))
    t+='!c%08lx 5\n'%(sum(t.encode()))
    t+='''!*Additional resource definitions can go below this line.
! Typing in a wrong place does nothing, instead of locking the keyboard
wc3270.oerrLock: False
! Take the entries out of the File menu that PICO/OS has no use for, such as
! the Session Wizard, which is a separate program
wc3270.secure: True
'''
    return t


if __name__ == '__main__':
    from pathlib import Path
    letters=Path(__file__).resolve().parent.parent/'run/system/letters'
    for name,size in (('small',14),('medium',17),('large',20)):
        (letters/(name+'.wc3270')).write_text(session(size),newline='\r\n')
