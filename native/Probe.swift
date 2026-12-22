#if targetEnvironment(simulator)
import UIKit
import WebKit

extension GameViewController {
    func probe(_ web: WKWebView) {
        let state = """
        (()=>JSON.stringify({
          level:document.querySelector('#name')?.textContent,
          clock:document.querySelector('#clock')?.textContent,
          webgl:!!document.querySelector('#scene')?.getContext('webgl2'),
          avatar:document.querySelector('.foe')?.naturalWidth>0,
          controls:document.querySelector('.stick')?.clientWidth>0,
          touch:navigator.maxTouchPoints,
          paused:document.querySelector('dialog')?.open,
          message:document.querySelector('dialog')?.textContent,
          width:innerWidth,height:innerHeight
        }))()
        """
        func record(_ name:String){
            web.evaluateJavaScript(state){ value, error in
                let dest = FileManager.default.urls(for: .documentDirectory,in:.userDomainMask)[0].appendingPathComponent(name+".json")
                let message = (value as? String) ?? String(describing:error)
                try? message.write(to:dest,atomically:true,encoding:.utf8)
            }
        }
        DispatchQueue.main.asyncAfter(deadline:.now()+2.0){
            record("launch")
        }
        DispatchQueue.main.asyncAfter(deadline:.now()+5.0){
            web.evaluateJavaScript("""
                document.body.dispatchEvent(new KeyboardEvent('keydown',{code:'ArrowRight',bubbles:true}))
                """,completionHandler:nil)
        }
        DispatchQueue.main.asyncAfter(deadline:.now()+6.1){
            web.evaluateJavaScript("""
                document.body.dispatchEvent(new KeyboardEvent('keyup',{code:'ArrowRight',bubbles:true}))
                document.body.dispatchEvent(new KeyboardEvent('keydown',{code:'Space',bubbles:true}))
                document.body.dispatchEvent(new KeyboardEvent('keyup',{code:'Space',bubbles:true}))
                """,completionHandler:nil)
        }
        DispatchQueue.main.asyncAfter(deadline:.now()+7.0){
            web.evaluateJavaScript("document.querySelector('[data-action=pause]').click()",completionHandler:nil)
        }
        DispatchQueue.main.asyncAfter(deadline:.now()+8.0){
            record("played")
        }
    }
}
#endif
