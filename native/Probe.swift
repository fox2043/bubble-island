#if targetEnvironment(simulator)
import UIKit
import WebKit

extension GameViewController: WKScriptMessageHandler {
    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage) {
        guard let info = message.body as? [String:Any], let name = info["test"] as? String,
              ["launch","moving","played","error"].contains(name) else { return }
        let dir = FileManager.default.urls(for: .documentDirectory, in:.userDomainMask)[0]
        if let data = try? JSONSerialization.data(withJSONObject:info) {
            try? data.write(to:dir.appendingPathComponent(name+".json"), options:.atomic)
        }
    }
    func probe(_ web: WKWebView) {
        web.evaluateJavaScript("""
        (()=>{
          const q=s=>document.querySelector(s), clock=()=>q('#clock').textContent
          const key=(type,code)=>document.body.dispatchEvent(new KeyboardEvent(type,{code,bubbles:true}))
          let frames=0
          const report=test=>window.webkit.messageHandlers.probe.postMessage({
            test,frames,level:q('#name').textContent,clock:clock(),
            webgl:!!q('#scene').getContext('webgl2'),avatar:q('.foe').naturalWidth>0,
            controls:q('.stick').clientWidth>0&&q('.go').clientWidth>0,
            touch:navigator.maxTouchPoints,paused:q('dialog').open,message:q('dialog').textContent,
            lostHearts:document.querySelectorAll('#hearts .missing').length,
            width:innerWidth,height:innerHeight
          })
          let phase=0
          function step(){
            frames++
            if(phase===0&&frames>=4&&q('.foe').naturalWidth>0){
              report('launch')
              phase=1
              setTimeout(()=>{key('keydown','ArrowRight');phase=2},4500)
            }else if(phase===2&&clock()!=='00:00'){
              key('keyup','ArrowRight')
              key('keydown','Space')
              key('keyup','Space')
              report('moving')
              phase=3
            }else if(phase===3&&q('#hearts .missing')){
              q('[data-action=pause]').click()
              requestAnimationFrame(()=>report('played'))
              return
            }
            if(clock()>'00:08'||frames>2500){report('error');return}
            requestAnimationFrame(step)
          }
          requestAnimationFrame(step)
        })()
        """, completionHandler:nil)
    }
}
#endif
